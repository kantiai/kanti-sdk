import io.kantiai.KantiGdx;
import java.nio.file.*;
import java.util.*;
public class Speaker {
    public static void main(String[] args)throws Exception{
        final class Capture implements KantiGdx.Output {
            float mouth;
            int count, hash;
            public void writeSamples(short[] block, int offset, int n){
                count+=n;
                for(int i=offset;i<offset+n;i++){
                    int v=block[i];
                    hash=(hash^(v&255))*16777619;
                    hash=(hash^((v>>8)&255))*16777619;
                }
            }
        }
        Capture out=new Capture();
        KantiGdx voice=new KantiGdx(out,v->out.mouth=v);
        List<String> expected=Files.readAllLines(Path.of("test/expected.txt"));
        int i=0;
        for(String line:Files.readAllLines(Path.of("test/sentences.txt"))){
            out.count=0;
            out.hash=0x811c9dc5;
            voice.speak(line).get();
            String row=(i+1)+" "+out.count+" "+Integer.toUnsignedString(out.hash);
            if(!row.equals(expected.get(i++))||out.mouth!=0)throw new AssertionError(row);
        }
        if(i!=50)throw new AssertionError();
        System.out.println("libGDX output callback 50/50");
    }
}
