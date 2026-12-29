// Copyright 2026 Kanti AI. Apache-2.0.
#pragma once
#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "KantiComponent.generated.h"

class USoundWaveProcedural;
class UAudioComponent;
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FKantiAudio, const TArray<uint8>&, PCM);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FKantiLevel, float, Level);
UENUM(BlueprintType)
enum class EKantiError : uint8 { EmptyText, NoSpeech };
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FKantiFailed, EKantiError, Error);

UCLASS(ClassGroup=(Audio), meta=(BlueprintSpawnableComponent))
class KANTI_API UKantiComponent : public UActorComponent
{
    GENERATED_BODY()
public:
    UKantiComponent();
    static constexpr int32 SampleRate = 24000;
    UPROPERTY(BlueprintAssignable, Category="Kanti") FKantiAudio OnSamples;
    UPROPERTY(BlueprintAssignable, Category="Kanti") FKantiAudio OnSay;
    UPROPERTY(BlueprintAssignable, Category="Kanti") FKantiLevel Loudness;
    UPROPERTY(BlueprintAssignable, Category="Kanti") FKantiFailed Failed;
    UFUNCTION(BlueprintCallable, Category="Kanti") void Speak(const FString& Text, int32 Seed = 1592594996);
    UFUNCTION(BlueprintCallable, Category="Kanti") void Say(const FString& Text, int32 Seed = 1592594996);
    UFUNCTION(BlueprintCallable, Category="Kanti") void Stream(const FString& Text, int32 Seed = 1592594996);
    virtual void TickComponent(float Delta, ELevelTick Kind, FActorComponentTickFunction* Tick) override;
    virtual void EndPlay(const EEndPlayReason::Type Reason) override;
private:
    void Submit(const FString& Text, int32 Seed, bool bPlay, bool bStream);
    UPROPERTY(Transient) TObjectPtr<USoundWaveProcedural> Wave;
    UPROPERTY(Transient) TObjectPtr<UAudioComponent> Audio;
    TArray<float> Levels;
    int32 TotalBytes = 0;
    int64 Revision = 0;
};
