// Copyright 2026 Kanti AI. Apache-2.0.
using UnrealBuildTool;
using System.IO;
public class Kanti : ModuleRules
{
    public Kanti(ReadOnlyTargetRules Target) : base(Target)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new[] {"Core", "CoreUObject", "Engine"});
        PrivateDependencyModuleNames.Add("Projects");
        string Platform = Target.Platform.ToString();
        PublicAdditionalLibraries.Add(Path.Combine(ModuleDirectory, "..", "ThirdParty",
            Platform, Platform == "Win64" ? "kanti.lib" : "libkanti.a"));
    }
}
