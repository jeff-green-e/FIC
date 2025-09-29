$clientId = "96fb44a9-2f40-4803-a1d0-04e384481e03" # The App Registration client ID in the source tenant 
$imdsUrl = "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=api://AzureADTokenExchange&client_id=29a34f9d-5b44-49b2-8c68-3d6b70fac3b3"
$response = Invoke-RestMethod -Headers @{ Metadata = "true" } -Uri $imdsUrl -Method GET $managedIdentityToken = "$($response.access_token)"
$tenantId = "2e36a82a-1c63-4da5-bd70-0fc190e4964c" # The target Entra tenant
$tokenUrl = "https://login.microsoftonline.com/$tenantId/oauth2/v2.0/token" 
$body = @{ 
    client_id = $clientId 
    client_assertion_type = "urn:ietf:params:oauth:client-assertion-type:jwt-bearer" 
    client_assertion = $managedIdentityToken 
    grant_type = "client_credentials" 
    scope = "https://graph.microsoft.com/.default" 
    }
$graphTokenResponse = Invoke-RestMethod -Uri $tokenUrl -Method POST -ContentType "application/x-www-form-urlencoded" -Body $body -Verbose 
$graphAccessToken = $graphTokenResponse.access_token
Connect-MgGraph -AccessToken ($graphAccessToken | ConvertTo-SecureString -AsPlainText -Force)
get-mguser 
Disconnect-Graph
