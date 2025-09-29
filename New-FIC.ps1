#requires -Modules Microsoft.Graph, Az.Resources

#TODO param this up
#spoke1
$TenantA = "67b9c43b-672e-4f5a-8b46-f97dedcba1ed"
$vmName = "vm-migrator-xbpps1-eastus2-001"
$vmResourceGroupName = "rg-activedirectory-xbpps1-eastus2-001"
$appName = "GT-Entra-Data-Collector2"
$uamiName = "svc-" + ($appName.ToLower())
$uamiLocation = "EastUS"
$uamiResourceGroupName = "xbpps1-rg-aa-eus-01"

#hub
$TenantB = "2e36a82a-1c63-4da5-bd70-0fc190e4964c"
#$TenantBAdminUpn = "" #TODO this isnt actually used anywhere

# --- TENANT A ---
#Connect Graph
if( Get-MGContext)
{
    Disconnect-MgGraph -ErrorAction SilentlyContinue
}
Connect-MgGraph -TenantId $TenantA -Scopes "Application.ReadWrite.All", "AppRoleAssignment.ReadWrite.All", "Directory.ReadWrite.All"

#Create App Reg
$app = New-MgApplication -DisplayName $appName -SignInAudience AzureADMultipleOrgs -Api @{ RequestedAccessTokenVersion = 2 }
$appSp = New-MgServicePrincipal -AppId $app.AppId

#Grant App Reg Permissions
$permissionName = "User.Read.All" #TODO param
$graphAppId = "00000003-0000-0000-c000-000000000000" # Microsoft Graph
$graphSp = Get-MgServicePrincipal -Filter "AppId eq '$graphAppId'"
$graphPermission = $graphSp.AppRoles | Where-Object { $_.Value -eq $permissionName -and $_.AllowedMemberTypes -contains "Application" }

$requiredResourceAccess = @(
    @{
        ResourceAppId = $graphAppId
        ResourceAccess = @(
            @{
                Id = $graphPermission.Id
                Type = "Role"
            }
        )
    }
)

Update-MgApplication -ApplicationId $app.Id -RequiredResourceAccess $requiredResourceAccess

New-MgServicePrincipalAppRoleAssignment -ServicePrincipalId $appSp.Id -PrincipalId $appSp.Id -ResourceId $graphSp.Id -AppRoleId $graphPermission.Id

#Connect to Azure
if( Get-AzContext)
{
    Disconnect-AzAccount -ErrorAction SilentlyContinue
}
Connect-AzAccount -Tenant $TenantA #| Out-Null #TODO this popup auth box shows up behind vscode.....

#Create UAMI
$uami = New-AzUserAssignedIdentity -ResourceGroupName $uamiResourceGroupName -Name $uamiName -Location $uamiLocation #TODO resourcegroupname or id

#Attach UAMI to VM
$vm = Get-AzVM -ResourceGroupName $vmResourceGroupName -Name $vmName #TODO vm name or id
$vm.Identity.UserAssignedIdentities.Add($uami.Id, @{})
Update-AzVM -VM $vm -ResourceGroupName $vmResourceGroupName #| Out-Null

#Create Federated Identity Credential on App Reg
$issuer = "https://login.microsoftonline.com/$($TenantA)/v2.0"
$appObj = Get-MgApplication -Filter "AppId eq '$($app.AppId)'"
$federatedCred = @{
    Name = $appName
    Issuer = $issuer
    Subject = $uami.PrincipalId
    Description = $appName
    Audiences = @("api://AzureADTokenExchange")
}
New-MgApplicationFederatedIdentityCredential -ApplicationId $appObj.Id -BodyParameter $federatedCred #| Out-Null


#TODO break this apart by switch?
# --- TENANT B --- #
#Connect Graph
Disconnect-MgGraph -ErrorAction SilentlyContinue
Connect-MgGraph -TenantId $TenantB -Scopes "Application.ReadWrite.All", "AppRoleAssignment.ReadWrite.All", "Directory.ReadWrite.All"

#App Reg
New-MgServicePrincipal -AppId $app.AppId #| Out-Null

#Admin Consent Permissions
$consentUrl = "https://login.microsoftonline.com/$TenantB/adminconsent?client_id=$($app.AppId)"
Start-Process $consentUrl
