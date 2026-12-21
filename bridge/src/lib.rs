use std::cell::RefCell;
use std::rc::Rc;
use wasm_bindgen::prelude::*;
use wasm_bindgen::JsCast;

#[derive(Default)]
struct Acc {
    n: u32,
    ax: f64,
    ay: f64,
    az: f64,
    hdg: Option<f64>,
}

pub fn payload_json(n: u32, ax: f64, ay: f64, az: f64, hdg: Option<f64>) -> String {
    let k = if n == 0 { 1.0 } else { n as f64 };
    serde_json::json!({
        "event_type": "sensor",
        "client_payload": {
            "dev": "phone-web",
            "accel": format!("{:.2},{:.2},{:.2}", ax / k, ay / k, az / k),
            "hdg": hdg,
            "lux": serde_json::Value::Null,
            "n": n
        }
    })
    .to_string()
}

#[wasm_bindgen]
pub fn start(repo: String, token: String) -> Result<(), JsValue> {
    let win = web_sys::window().ok_or_else(|| JsValue::from_str("no window"))?;
    let acc = Rc::new(RefCell::new(Acc::default()));

    let a = acc.clone();
    let on_motion = Closure::<dyn FnMut(web_sys::DeviceMotionEvent)>::new(move |e: web_sys::DeviceMotionEvent| {
        if let Some(g) = e.acceleration_including_gravity() {
            let mut s = a.borrow_mut();
            s.n += 1;
            s.ax += g.x().unwrap_or(0.0);
            s.ay += g.y().unwrap_or(0.0);
            s.az += g.z().unwrap_or(0.0);
        }
    });
    win.add_event_listener_with_callback("devicemotion", on_motion.as_ref().unchecked_ref())?;
    on_motion.forget();

    let h = acc.clone();
    let on_orient = Closure::<dyn FnMut(web_sys::DeviceOrientationEvent)>::new(move |e: web_sys::DeviceOrientationEvent| {
        if let Some(al) = e.alpha() {
            h.borrow_mut().hdg = Some((360.0 - al) % 360.0);
        }
    });
    win.add_event_listener_with_callback("deviceorientationabsolute", on_orient.as_ref().unchecked_ref())?;
    on_orient.forget();

    let w2 = win.clone();
    let tick = Closure::<dyn FnMut()>::new(move || {
        let (body, ok) = {
            let mut s = acc.borrow_mut();
            let ok = s.n > 0;
            let b = payload_json(s.n, s.ax, s.ay, s.az, s.hdg);
            let keep = s.hdg;
            *s = Acc { hdg: keep, ..Acc::default() };
            (b, ok)
        };
        if !ok {
            return;
        }
        let (w, r, t) = (w2.clone(), repo.clone(), token.clone());
        wasm_bindgen_futures::spawn_local(async move {
            let _ = post(&w, &r, &t, &body).await;
        });
    });
    win.set_interval_with_callback_and_timeout_and_arguments_0(tick.as_ref().unchecked_ref(), 300_000)?;
    tick.forget();
    Ok(())
}

async fn post(w: &web_sys::Window, repo: &str, token: &str, body: &str) -> Result<(), JsValue> {
    let h = web_sys::Headers::new()?;
    h.set("Accept", "application/vnd.github+json")?;
    h.set("Authorization", &format!("Bearer {}", token))?;
    h.set("X-GitHub-Api-Version", "2022-11-28")?;
    h.set("Content-Type", "application/json")?;
    let init = web_sys::RequestInit::new();
    init.set_method("POST");
    init.set_headers(&h);
    init.set_body(&JsValue::from_str(body));
    let url = format!("https://api.github.com/repos/{}/dispatches", repo);
    let req = web_sys::Request::new_with_str_and_init(&url, &init)?;
    wasm_bindgen_futures::JsFuture::from(w.fetch_with_request(&req)).await?;
    Ok(())
}
