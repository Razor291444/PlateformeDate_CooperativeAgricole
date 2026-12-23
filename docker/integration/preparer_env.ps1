# Cree docker/integration/.env avec des mots de passe tires au hasard. N'ecrase
# jamais un .env existant et n'affiche aucun mot de passe.
$ErrorActionPreference = 'Stop'
$cible = Join-Path $PSScriptRoot '.env'
if (Test-Path $cible) { Write-Output "$cible existe deja : rien n'est change."; exit 0 }
$alea = [System.Security.Cryptography.RandomNumberGenerator]::Create()
function Nouveau-Secret {
    $octets = New-Object byte[] 96
    $alea.GetBytes($octets)
    'C' + ([Convert]::ToBase64String($octets) -replace '[^A-Za-z0-9]', '').Substring(0, 27)
}
$lignes = Get-Content (Join-Path $PSScriptRoot '.env.example') | ForEach-Object {
    if ($_ -match '^(ORACLE_PASSWORD|APP_USER_PASSWORD|MDP_[A-Z_]+)=$') { "$($Matches[1])=$(Nouveau-Secret)" } else { $_ }
}
[System.IO.File]::WriteAllText($cible, ($lignes -join "`n") + "`n")
New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot 'journal') | Out-Null
Write-Output "$cible cree : $(($lignes | Where-Object { $_ -match '^(ORACLE_PASSWORD|APP_USER_PASSWORD|MDP_[A-Z_]+)=.' }).Count) mots de passe, non affiches."
