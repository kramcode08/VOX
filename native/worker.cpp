// stdin: u32 prompt length, prompt, then repeated u32 sample count + float32 PCM.
// stdout: u32 byte count and UTF-8. All fields little endian on Apple silicon.
#include <whisper.h>
#include <cstdio>
#include <vector>
#include <string>
#include <algorithm>
#include <sys/resource.h>
static void silent(enum ggml_log_level, const char *, void *) {}
int main(int argc, char **argv) {
    struct rlimit limit = {0, 0};
    setrlimit(RLIMIT_CORE, &limit);
    if (argc != 3) return 1;
    whisper_log_set(silent, nullptr);
    ggml_log_set(silent, nullptr);
    auto opts = whisper_context_default_params();
    auto ctx = whisper_init_from_file_with_params(argv[1], opts);
    if (!ctx) return 2;
    uint32_t size;
    if (!fread(&size, 4, 1, stdin) || size > 8192) return 3;
    std::string hints(size, 0);
    if (fread(hints.data(), 1, size, stdin) != size) return 4;
    auto p = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
    p.n_threads = 4;
    p.print_progress = p.print_realtime = p.print_special = p.print_timestamps = false;
    p.translate = false;
    p.language = argv[2];
    p.no_context = true;
    p.suppress_nst = true;
    p.temperature_inc = 0;
    p.greedy.best_of = 1;
    p.initial_prompt = hints.empty() ? nullptr : hints.c_str();
    while (fread(&size, 4, 1, stdin)) {
        if (size > 16*16000 || !size) return 5;
        std::vector<float> frames(std::max(size, 17600u), 0);
        if (fread(frames.data(), 4, size, stdin) != size) return 6;
        // Short utterances need less encoder work. Long windows and uncertain
        // decodes retain the model's normal context for overlap accuracy.
        p.audio_ctx = size <= 8*16000 ? (int)(((size / 320 + 240) / 32 + 1) * 32) : 0;
        std::string out;
        for (;;) {
            if (whisper_full(ctx, p, frames.data(), (int)frames.size())) return 7;
            out.clear();
            for (int i=0; i<whisper_full_n_segments(ctx); i++) {
                if (whisper_full_get_segment_no_speech_prob(ctx, i) < 0.72f)
                    out += whisper_full_get_segment_text(ctx, i);
            }
            if (!p.audio_ctx) break;
            // Retry suspiciously dense or looping speech once before publishing.
            auto words = std::count(out.begin(), out.end(), ' ');
            bool repeated = out.size() >= 48 && out.find(out.substr(out.size()-24)) < out.size()-24;
            if (!repeated && words <= 8 + size*6/16000) break;
            p.audio_ctx = 0;
        }
        uint32_t length = (uint32_t)out.size();
        if (!fwrite(&length, 4, 1, stdout) || fwrite(out.data(),1,length,stdout)!=length || fflush(stdout)) break;
    }
    whisper_free(ctx);
    return 0;
}
