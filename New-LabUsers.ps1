# New-LabUsers.ps1 - creates 5 department OUs and 150 test users in lab.local
$domain = "DC=lab,DC=local"
$departments = "IT","HR","Finance","Sales","Operations"

# 1. Create a parent OU and one OU per department
New-ADOrganizationalUnit -Name "LabUsers" -Path $domain
foreach ($dept in $departments) {
    New-ADOrganizationalUnit -Name $dept -Path "OU=LabUsers,$domain"
}

# 2. Create 30 users per department (150 total) with fake names
$firstNames = "Alex","Jordan","Taylor","Morgan","Casey","Riley","Avery","Jamie","Quinn","Drew"
$lastNames  = "Lee","Patel","Nguyen","Smith","Brown","Wilson","Chen","Singh","Martin","Clark"
$password   = Read-Host "Enter a starting password for all users" -AsSecureString
$n = 0

foreach ($dept in $departments) {
    for ($i = 1; $i -le 30; $i++) {
        $n++
        $first = Get-Random $firstNames
        $last  = Get-Random $lastNames
        $user  = "$($first.ToLower()).$($last.ToLower())$n"

        New-ADUser -Name "$first $last $n" -GivenName $first -Surname $last `
            -SamAccountName $user -UserPrincipalName "$user@lab.local" `
            -Department $dept -Path "OU=$dept,OU=LabUsers,$domain" `
            -AccountPassword $password -ChangePasswordAtLogon $true -Enabled $true
    }
}
Write-Host "Created $n users across $($departments.Count) OUs"
