package io.kantiai;

import java.io.*;
import java.nio.file.*;
import java.util.concurrent.*;
import java.util.function.*;

public final class Voice {
    public static final int sampleRate = 24000, SEED = 0x5eed1234;
    private static final ExecutorService worker = Executors.newSingleThreadExecutor(r -> {
        Thread t = new Thread(r,"Kanti Tiny");
        t.setDaemon(true);
        return t;
    });
    private static boolean loaded;
    private static native int render(String text,int seed,Consumer<short[]> output);

    private static void load() {
        if(!loaded) {
            String file=System.getProperty("kanti.library");
            if(file!=null) System.load(file);
            else {
                String library=System.mapLibraryName("kantijni");
                try (InputStream data=Voice.class.getResourceAsStream("/native/"+library)) {
                    if (data==null) throw new UnsatisfiedLinkError("Provide -Dkanti.library for this platform.");
                    Path path=Files.createTempFile("kanti-",library);
                    path.toFile().deleteOnExit();
                    try (OutputStream out=Files.newOutputStream(path)) { data.transferTo(out); }
                    System.load(path.toAbsolutePath().toString());
                } catch (IOException ex) { throw new UncheckedIOException(ex); }
            }
            loaded=true;
        }
    }

    public static CompletableFuture<Void> stream(String text,Consumer<short[]> output) {
        return stream(text,output,SEED);
    }
    public static CompletableFuture<Void> stream(String text,Consumer<short[]> output,int seed) {
        if(text==null || text.trim().isEmpty() || text.indexOf(0)>=0)
            throw new IllegalArgumentException("Enter non-empty English text.");
        if(output==null) throw new IllegalArgumentException("Provide an audio callback.");
        return CompletableFuture.runAsync(()->{
            load();
            if(render(text,seed,output)!=0) throw new IllegalArgumentException("No speech in this line.");
        },worker);
    }
    public static CompletableFuture<short[]> say(String text){return say(text,SEED);}
    public static CompletableFuture<short[]> say(String text,int seed) {
        java.util.ArrayList<short[]> blocks=new java.util.ArrayList<>();
        return stream(text,blocks::add,seed).thenApplyAsync(done->{
            int n=0;
            for(short[] b:blocks)n+=b.length;
            short[] samples=new short[n];
            int at=0;
            for(short[] b:blocks){System.arraycopy(b,0,samples,at,b.length);at+=b.length;}
            return samples;
        },worker);
    }
    public static float loudness(short[] block){
        double power=0;
        for(short v:block)power+=(double)v*v;
        return (float)Math.min(1,6*Math.sqrt(power/Math.max(1,block.length))/32768);
    }
}
