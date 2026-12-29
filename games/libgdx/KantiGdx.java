package io.kantiai;

import java.util.concurrent.CompletableFuture;
import java.util.function.Consumer;

public final class KantiGdx {
    public interface Output { void writeSamples(short[] data,int offset,int count); }
    private final Output device;
    private final Consumer<Float> loudness;
    public KantiGdx(Output out,Consumer<Float> meter){device=out;loudness=meter;}
    public CompletableFuture<Void> speak(String text){return speak(text, Voice.SEED);}
    public CompletableFuture<Void> speak(String text,int seed){
        return Voice.stream(text,block->{
            device.writeSamples(block,0,block.length);
            loudness.accept(Voice.loudness(block));
        },seed).whenComplete((v,e)->loudness.accept(0f));
    }
}
