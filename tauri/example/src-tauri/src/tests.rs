// The calls the page makes, sent through Tauri with the permissions of this app.
use serde_json::{json, Value};
use tauri::ipc::{CallbackFn, InvokeBody, InvokeResponseBody};
use tauri::test::{get_ipc_response, mock_builder, MockRuntime, INVOKE_KEY};
use tauri::webview::InvokeRequest;
use tauri::{Manager, WebviewWindow, WebviewWindowBuilder};

fn call(window: &WebviewWindow<MockRuntime>, cmd: &str, body: Value) -> Result<InvokeResponseBody, Value> {
    get_ipc_response(
        window,
        InvokeRequest {
            cmd: cmd.into(),
            callback: CallbackFn(0),
            error: CallbackFn(1),
            url: if cfg!(windows) { "http://tauri.localhost" } else { "tauri://localhost" }.parse().unwrap(),
            body: InvokeBody::Json(body),
            headers: Default::default(),
            invoke_key: INVOKE_KEY.into(),
        },
    )
}

#[test]
fn the_page_may_call_the_voice() {
    let app = super::kettle(mock_builder())
        .build(tauri::generate_context!(test = true))
        .unwrap();
    let main = match app.get_webview_window("main") {
        Some(window) => window,
        None => WebviewWindowBuilder::new(&app, "main", Default::default()).build().unwrap(),
    };

    let wav = match call(&main, "plugin:kanti-tts|wav", json!({"text": "Good morning."})).unwrap() {
        InvokeResponseBody::Raw(bytes) => bytes,
        other => panic!("{other:?}"),
    };
    assert_eq!(&wav[..4], b"RIFF");
    assert!(wav.len() > 24_000);

    call(&main, "plugin:kanti-tts|set_volume", json!({"volume": 0.0})).unwrap();
    call(&main, "plugin:kanti-tts|stop", json!({})).unwrap();
    call(&main, "remind", json!({"text": "Tea.", "seconds": 100})).unwrap();
    let error = call(&main, "plugin:kanti-tts|speak", json!({"text": "  "})).unwrap_err();
    assert!(error.as_str().is_some_and(|e| !e.is_empty()), "{error}");

    // Another window has no permission.
    let other = WebviewWindowBuilder::new(&app, "other", Default::default()).build().unwrap();
    let refused = call(&other, "plugin:kanti-tts|wav", json!({"text": "Good morning."})).unwrap_err();
    assert!(refused.to_string().contains("not allowed"), "{refused}");
}
