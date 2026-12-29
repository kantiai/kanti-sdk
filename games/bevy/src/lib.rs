use std::ffi::{c_char, c_void, CString};
use std::sync::{Mutex, mpsc::{self, Receiver, Sender}};
use std::thread;

pub const SAMPLE_RATE: u32 = 24000;
pub const SEED: u32 = 0x5eed1234;
static LOCK: Mutex<()> = Mutex::new(());

#[derive(Debug, PartialEq)]
pub enum Error { Text, Synthesis, Worker }
pub type Task<T> = Receiver<Result<T,Error>>;

#[link(name="kanti", kind="static")]
extern "C" {
    fn voice_render(text: *const c_char, seed: u32,
        sink: extern "C" fn(*const i16,i32,*mut c_void), user: *mut c_void) -> i32;
}

enum Sink {
    Collect(Vec<i16>),
    Blocks(Sender<Result<Vec<i16>,Error>>),
}
extern "C" fn receive(ptr:*const i16, n:i32, user:*mut c_void) {
    // The native call owns the pointers until this callback returns.
    let sink=unsafe { &mut *user.cast::<Sink>() };
    let block=unsafe { std::slice::from_raw_parts(ptr,n as usize) };
    match sink {
        Sink::Collect(samples)=>samples.extend_from_slice(block),
        Sink::Blocks(tx)=>{ let _=tx.send(Ok(block.to_vec())); }
    }
}
fn run(text:&str, seed:u32, sink:&mut Sink)->Result<(),Error>{
    if text.trim().is_empty() {return Err(Error::Text)}
    let line=CString::new(text).map_err(|_| Error::Text)?;
    let _guard=LOCK.lock().map_err(|_|Error::Worker)?;
    let rc=unsafe { voice_render(line.as_ptr(),seed,receive,(sink as *mut Sink).cast()) };
    if rc==0 {Ok(())} else {Err(Error::Synthesis)}
}
fn render(text:&str,seed:u32)->Result<Vec<i16>,Error>{
    let mut sink=Sink::Collect(Vec::new());
    run(text,seed,&mut sink)?;
    match sink {Sink::Collect(x)=>Ok(x), _=>unreachable!()}
}
fn work<T:Send+'static>(f:impl FnOnce()->Result<T,Error>+Send+'static)->Task<T>{
    let (tx,rx)=mpsc::channel();
    thread::spawn(move||{let _=tx.send(f());});
    rx
}
pub fn say(text:impl Into<String>)->Task<Vec<i16>> {say_seeded(text,SEED)}
pub fn say_seeded(text:impl Into<String>,seed:u32)->Task<Vec<i16>>{
    let line=text.into();
    work(move||render(&line,seed))
}
pub fn stream(text:impl Into<String>)->Task<Vec<i16>>{stream_seeded(text,SEED)}
pub fn stream_seeded(text:impl Into<String>,seed:u32)->Task<Vec<i16>>{
    let line=text.into();
    let (tx,rx)=mpsc::channel();
    thread::spawn(move||{
        if let Err(e)=run(&line,seed,&mut Sink::Blocks(tx.clone())){let _=tx.send(Err(e));}
    });
    rx
}
pub struct Clip {pub wav:Vec<u8>, pub levels:Vec<f32>}
pub fn speak(text:impl Into<String>)->Task<Clip>{speak_seeded(text,SEED)}
pub fn speak_seeded(text:impl Into<String>,seed:u32)->Task<Clip>{
    let line=text.into();
    work(move||{
        let pcm=render(&line,seed)?;
        let n=(pcm.len()*2) as u32;
        let mut wav=Vec::with_capacity(44+n as usize);
        wav.extend(b"RIFF");wav.extend((36+n).to_le_bytes());wav.extend(b"WAVEfmt ");
        for v in [16,65537,SAMPLE_RATE,SAMPLE_RATE*2,1048578] {wav.extend(v.to_le_bytes());}
        wav.extend(b"data");wav.extend(n.to_le_bytes());
        for v in &pcm {wav.extend(v.to_le_bytes());}
        let levels=pcm.chunks(480).map(|w|{
            let power=w.iter().map(|&v|(v as f32/32768.).powi(2)).sum::<f32>();
            (6.0*(power/w.len() as f32).sqrt()).min(1.)
        }).collect();
        Ok(Clip{wav,levels})
    })
}
