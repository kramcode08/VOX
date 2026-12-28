use std::ffi::{c_char, CStr, CString};
use tauri::Manager;
unsafe extern "C" {
    fn vox_request(input: *const c_char) -> *mut c_char;
    fn vox_free(output: *mut c_char);
}
fn bridge(request: String) -> Result<String, String> {
    let input = CString::new(request).map_err(|_| "Invalid request")?;
    // Swift owns UI state. Only call from the macOS main thread.
    unsafe {
        let ptr = vox_request(input.as_ptr());
        if ptr.is_null() {
            return Err("Native bridge unavailable".into());
        }
        let value = CStr::from_ptr(ptr).to_string_lossy().into_owned();
        vox_free(ptr);
        Ok(value)
    }
}
#[tauri::command]
fn native(window: tauri::WebviewWindow, request: String) -> Result<String, String> {
    if window.label() != "main" || request.len() > 262144 {
        return Err("Invalid request".into());
    }
    bridge(request)
}
fn main() {
    tauri::Builder::default()
        .setup(|app| {
            app.set_activation_policy(tauri::ActivationPolicy::Accessory);
            let window = app.get_webview_window("main").unwrap();
            window.center()?;
            if bridge(r#"{"action":"launch"}"#.into())? != "background" {
                window.show()?;
                window.set_focus()?;
            }
            Ok(())
        })
        .on_window_event(|window, event| {
            if let tauri::WindowEvent::CloseRequested { api, .. } = event {
                api.prevent_close();
                let _ = bridge(r#"{"action":"close"}"#.into());
                let _ = window.hide();
            }
        })
        .invoke_handler(tauri::generate_handler![native])
        .build(tauri::generate_context!())
        .expect("Unable to launch VOX")
        .run(|app, event| {
            if let tauri::RunEvent::Reopen { .. } = event {
                if let Some(window) = app.get_webview_window("main") {
                    let _ = window.show();
                    let _ = window.set_focus();
                }
            }
        });
}
