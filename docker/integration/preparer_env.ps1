# Cree docker/integration/.env avec des mots de passe tires au hasard. N'affiche aucun
# mot de passe. Si .env existe deja, seules les variables absentes sont ajoutees a la
# fin : aucune valeur existante n'est changee.
$ErrorActionPreference = 'Stop'
$cible = Join-Path $PSScriptRoot '.env'
$alea = [System.Security.Cryptography.RandomNumberGenerator]::Create()
function Nouveau-Secret {
    $octets = New-Object byte[] 96
    $alea.GetBytes($octets)
    'C' + ([Convert]::ToBase64String($octets) -replace '[^A-Za-z0-9]', '').Substring(0, 27)
}
$lignes = Get-Content (Join-Path $PSScriptRoot '.env.example') | ForEach-Object {
    if ($_ -match '^(ORACLE_PASSWORD|APP_USER_PASSWORD|MDP_[A-Z_]+)=$') { "$($Matches[1])=$(Nouveau-Secret)" } else { $_ }
}
foreach ($d in 'journal', 'echanges') { New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot $d) | Out-Null }
if (Test-Path $cible) {
    $ancien = [System.IO.File]::ReadAllText($cible)
    $presents = [regex]::Matches($ancien, '(?m)^([A-Z0-9_]+)=') | ForEach-Object { $_.Groups[1].Value }
    $ajouts = @($lignes | Where-Object { $_ -match '^([A-Z0-9_]+)=' -and $presents -notcontains $Matches[1] })
    if ($ajouts.Count -eq 0) { Write-Output "$cible est complet : rien n'est change."; exit 0 }
    $separateur = if ($ancien.EndsWith("`n")) { '' } else { "`n" }
    [System.IO.File]::AppendAllText($cible, $separateur + ($ajouts -join "`n") + "`n")
    Write-Output "$cible complete : $(($ajouts | ForEach-Object { ($_ -split '=')[0] }) -join ', '). Aucune valeur existante changee."
    exit 0
}
[System.IO.File]::WriteAllText($cible, ($lignes -join "`n") + "`n")
Write-Output "$cible cree : $(($lignes | Where-Object { $_ -match '^(ORACLE_PASSWORD|APP_USER_PASSWORD|MDP_[A-Z_]+)=.' }).Count) mots de passe, non affiches."
