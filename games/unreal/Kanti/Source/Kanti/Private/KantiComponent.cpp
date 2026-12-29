// Copyright 2026 Kanti AI. Apache-2.0.
#include "KantiComponent.h"
#include "Async/Async.h"
#include "Components/AudioComponent.h"
#include "GameFramework/Actor.h"
#include "Kismet/GameplayStatics.h"
#include "Misc/ScopeLock.h"
#include "Modules/ModuleManager.h"
#include "Sound/SoundWaveProcedural.h"

IMPLEMENT_MODULE(FDefaultModuleImpl, Kanti)

extern "C" int voice_render(const char*, uint32, void (*)(const int16*, int, void*), void*);
namespace KantiInternal
{
    static FCriticalSection Gate;
    struct FRender
    {
        TArray<uint8> PCM;
        TArray<float> Levels;
        TFunction<void(TArray<uint8>&&)> Block;
        static void Receive(const int16* Samples, int Count, void* User)
        {
            FRender& Job = *static_cast<FRender*>(User);
            Job.PCM.Append(reinterpret_cast<const uint8*>(Samples), Count * 2);
            if (Job.Block)
            {
                if (Job.PCM.Num() >= 7680) Job.Block(MoveTemp(Job.PCM));
                return;
            }
            float Power = 0.f;
            for (int i=0; i<Count; ++i) Power += FMath::Square(Samples[i] / 32768.f);
            Job.Levels.Add(FMath::Min(1.f, 6.f * FMath::Sqrt(Power / Count)));
        }
        bool Run(const FString& Text, uint32 Seed)
        {
            FScopeLock Lock(&Gate);
            int Result = voice_render(TCHAR_TO_UTF8(*Text), Seed, Receive, this);
            if (Block && PCM.Num()) Block(MoveTemp(PCM));
            return Result == 0;
        }
    };
}

UKantiComponent::UKantiComponent()
{
    PrimaryComponentTick.bCanEverTick = true;
    PrimaryComponentTick.bStartWithTickEnabled = false;
}
void UKantiComponent::Speak(const FString& Text, int32 Seed) { Submit(Text,Seed,true,false); }
void UKantiComponent::Say(const FString& Text, int32 Seed) { Submit(Text,Seed,false,false); }
void UKantiComponent::Stream(const FString& Text, int32 Seed) { Submit(Text,Seed,false,true); }

void UKantiComponent::Submit(const FString& Text, int32 Seed, bool bPlay, bool bStream)
{
    if (Text.TrimStartAndEnd().IsEmpty()) { Failed.Broadcast(EKantiError::EmptyText); return; }
    TWeakObjectPtr<UKantiComponent> Weak(this);
    const int64 Ticket = bPlay ? ++Revision : Revision;
    Async(EAsyncExecution::ThreadPool, [Weak,Text,Seed,bPlay,bStream,Ticket]()
    {
        KantiInternal::FRender Job;
        if (bStream)
        {
            Job.Block = [Weak](TArray<uint8>&& Part)
            {
                AsyncTask(ENamedThreads::GameThread,[Weak,Data=MoveTemp(Part)]()
                {
                    if (Weak.IsValid() && Weak->IsRegistered()) Weak->OnSamples.Broadcast(Data);
                });
            };
        }
        const bool Ok = Job.Run(Text,static_cast<uint32>(Seed));
        AsyncTask(ENamedThreads::GameThread,[Weak,Ok,bPlay,bStream,Ticket,
            Bytes=MoveTemp(Job.PCM),Envelope=MoveTemp(Job.Levels)]() mutable
        {
            UKantiComponent* Self = Weak.Get();
            if (!Self || !Self->IsRegistered()) return;
            if (!Ok) { Self->Failed.Broadcast(EKantiError::NoSpeech); return; }
            if (bStream) return;
            if (!bPlay) { Self->OnSay.Broadcast(Bytes); return; }
            if (Ticket != Self->Revision || !Self->GetOwner()) return;
            if (Self->Audio) Self->Audio->Stop();
            USoundWaveProcedural* Sound = NewObject<USoundWaveProcedural>(Self);
            Self->Wave = Sound;
            Sound->SetSampleRate(SampleRate);
            Sound->NumChannels = 1;
            Sound->Duration = static_cast<float>(Bytes.Num()) / (2 * SampleRate);
            Sound->bLooping = false;
            Sound->QueueAudio(Bytes.GetData(),Bytes.Num());
            Self->TotalBytes = Bytes.Num();
            Self->Levels = MoveTemp(Envelope);
            Self->Audio = UGameplayStatics::SpawnSoundAttached(Sound,Self->GetOwner()->GetRootComponent());
            Self->SetComponentTickEnabled(Self->Audio != nullptr);
        });
    });
}
void UKantiComponent::TickComponent(float Delta,ELevelTick Kind,FActorComponentTickFunction* Tick)
{
    Super::TickComponent(Delta,Kind,Tick);
    int32 Remaining = Wave ? Wave->GetAvailableAudioByteCount() : 0;
    int32 Index = (TotalBytes - Remaining) / 384;
    if (Remaining > 0 && IsValid(Audio) && Audio->IsPlaying())
    {
        Loudness.Broadcast(Levels.IsValidIndex(Index) ? Levels[Index] : 0.f);
        return;
    }
    if (IsValid(Audio)) Audio->Stop();
    Audio = nullptr;
    Wave = nullptr;
    Levels.Reset();
    SetComponentTickEnabled(false);
    Loudness.Broadcast(0.f);
}
void UKantiComponent::EndPlay(const EEndPlayReason::Type Reason)
{
    ++Revision;
    if (IsValid(Audio)) Audio->Stop();
    Super::EndPlay(Reason);
}

#if WITH_DEV_AUTOMATION_TESTS
#include "Misc/AutomationTest.h"
#include "KantiVectors.inl"
IMPLEMENT_SIMPLE_AUTOMATION_TEST(FKantiReference, "Kanti.Tiny.Reference", EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)
bool FKantiReference::RunTest(const FString& Parameters)
{
    for (const auto& Row : KantiVectors)
    {
        KantiInternal::FRender Job;
        if (!Job.Run(UTF8_TO_TCHAR(Row.Text), 0x5eed1234u)) return false;
        uint32 Hash = 2166136261u;
        for (uint8 Byte : Job.PCM) Hash = (Hash ^ Byte) * 16777619u;
        TestEqual(TEXT("Samples"),Job.PCM.Num()/2,Row.Count);
        TestEqual(TEXT("PCM checksum"),Hash,Row.Hash);
    }
    return true;
}
#endif
