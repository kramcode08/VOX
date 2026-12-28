"""Exercise the real worker only with whisper.cpp's public test fixture."""
import array, subprocess, sys, time, struct, wave
with wave.open('.build/whisper.cpp-1.9.5/samples/jfk.wav') as f:
    assert (f.getframerate(), f.getsampwidth(), f.getnchannels()) == (16000,2,1)
    audio = array.array('f',[s/32768 for s in array.array('h', f.readframes(f.getnframes()))])
p = subprocess.Popen(['.build/vox-asr',sys.argv[1],'en'],stdin=subprocess.PIPE,stdout=subprocess.PIPE)
p.stdin.write(struct.pack('<I',0))
for seconds in [2,4,6,8,10,12]:
    start = time.monotonic()
    block = audio[:seconds*16000]
    p.stdin.write(struct.pack('<I',len(block))+block.tobytes())
    p.stdin.flush()
    n, = struct.unpack('<I',p.stdout.read(4))
    result = p.stdout.read(n).decode().lower()
    print(seconds, 'seconds input', round((time.monotonic()-start)*1000), 'ms', len(result.split()), 'words', flush=True)
    if seconds == 6: assert 'country' in result
assert 'country can do for you' in result and 'you can do for your country' in result
p.stdin.close()
assert p.wait() == 0
