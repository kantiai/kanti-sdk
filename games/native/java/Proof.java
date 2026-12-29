import io.kantiai.Voice;
import java.nio.file.*;
import java.util.*;
public class Proof {
    public static void main(String[] args)throws Exception{
        List<String> expected=Files.readAllLines(Path.of("test/expected.txt"));
        int i=0;
        for(String line:Files.readAllLines(Path.of("test/sentences.txt"))){
            short[] pcm=Voice.say(line).get();
            int hash=0x811c9dc5;
            for(short x:pcm){hash=(hash^(x&255))*16777619;hash=(hash^((x>>8)&255))*16777619;}
            String row=(i+1)+" "+pcm.length+" "+Integer.toUnsignedString(hash);
            if(!row.equals(expected.get(i++)))throw new AssertionError(row);
        }
        if(i!=50)throw new AssertionError();
        System.out.println("JNI voice 50/50");
    }
}
