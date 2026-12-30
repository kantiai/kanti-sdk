@{
    RootModule        = 'KantiNotify.psm1'
    ModuleVersion     = '1.0.1'
    GUID              = '9f3c7d2a-4c1b-4b8e-9a21-8f7e6c5b4a3d'
    Author            = 'Kanti AI'
    CompanyName       = 'Kanti AI'
    Copyright         = '(c) 2026 Kanti AI. Apache-2.0.'
    Description       = 'English text to speech in 254 KB, engine included. Offline PowerShell speech and long-command notifications using Kanti Tiny.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @('Send-KantiSpeech', 'Invoke-KantiNotify')
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('TTS', 'Speech', 'Offline', 'Notify', 'Kanti')
            LicenseUri = 'https://github.com/kantiai/kanti-sdk/blob/main/LICENSE'
            ProjectUri = 'https://kantiai.com'
        }
    }
}
