use kanti_tts::*;
fn main(){
    let lines=include_str!("../../test/sentences.txt");
    let expected=include_str!("../../test/expected.txt");
    let mut count=0;
    for (i,(text,row)) in lines.lines().zip(expected.lines()).enumerate(){
        let pcm=say(text).recv().unwrap().unwrap();
        let hash=pcm.iter().flat_map(|x|x.to_le_bytes())
            .fold(2166136261u32,|h,x|(h^u32::from(x)).wrapping_mul(16777619));
        assert_eq!(format!("{} {} {}",i+1,pcm.len(),hash),row);
        if i==0 {
            assert_eq!(stream(text).into_iter().flat_map(Result::unwrap).collect::<Vec<_>>(),pcm);
            let clip=speak(text).recv().unwrap().unwrap();
            assert_eq!(clip.wav.len(),44+pcm.len()*2);
            assert_eq!(clip.wav[40..44],((pcm.len()*2) as u32).to_le_bytes());
            assert!(clip.levels.iter().any(|v|*v>0.0));
        }
        count+=1;
    }
    assert_eq!(count,50);
    assert_eq!(say(" ").recv().unwrap(),Err(Error::Text));
    println!("Rust voice 50/50 plus stream, WAV, meter, empty");
}
