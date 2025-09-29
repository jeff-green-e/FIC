# Cross Tenant Federated Identity Credential with UAMI
This guide walks through the process of creating a Federated Identity Credential (FIC) using a User Assigned Managed Identity (UAMI) across two Microsoft Entra tenants (Tenant A and Tenant B). This enables secure, passwordless, and scalable authentication for workloads running in one tenant to access resources in another—without needing secrets or certificates.

![Cross Tenant FIC Architecture](Pictures/FICArchitecture.png)

## Cross Tenant FIC/UAMI Authentication Flow

![Cross Tenant FIC Architecture](Pictures/FICAuthFlow.png)

# Azure Portal Breakdown

## Create a UAMI
A User Assigned Managed Identity is a standalone Azure resource that can be assigned to one or more Azure services (like VMs). It provides a secure identity for workloads to authenticate to Entra without managing credentials.
This identity becomes the subject of the federated credential. It allows the workload (e.g., a VM) to authenticate to Entra ID using its managed identity token.
![UAMI Creation](Pictures/UserAssignedManagedIdentityCreation.png)
*To create a new Managed Identitiy you will need at least contribuor access to a subscription.*
Search for "Managed Identities" in the top search bar.
Click "Create"

## Create an Application Registration
Register a new application in Tenant A to represent the workload identity in Entra ID. It defines the trust relationship and permissions the workload will use.
This app is the anchor for the federated identity. It’s where you define what identity (UAMI) is trusted and what resources it can access.
![App Reg Creation](Pictures/FICApplicationRegistration.png)
Add the following website as the redirect URI in app reg https://entra.microsoft.com. You can change this URI to suit your business needs.

## Add the UAMI to the FIC
The Federated Identity Credential links the UAMI to the app registration. It tells Entra ID to trust tokens issued to the UAMI by Entra.
![UAMI FIC Configuration](Pictures/FICAddCredential.png)

This is the core of workload identity federation. It allows the UAMI to exchange its token for an Entra ID token scoped to the app’s permissions—without needing secrets or certificates.
![UAMI FIC Configuration](Pictures/FICCreationPart1.png)

The subject is the unique identifier of the identity that will be presenting the token. In the case of a User Assigned Managed Identity (UAMI), this is the Object ID (PrincipalId) of the UAMI.
This tells Entra ID: “Only trust tokens issued to this specific identity.”
It ensures that only the designated UAMI can use this federated credential to request tokens for the app registration.

![UAMI FIC Configuration](Pictures/FICCreationPart2.png)
The audiences field defines who the token is intended for—essentially, what service or resource will accept the token. Ensure you are using ["api://AzureADTokenExchange"]

## Attach the UAMI to the VM
The UAMI must be assigned to the workload (e.g., a virtual machine) so that it can request tokens on behalf of the identity.
This step enables the VM to act as the UAMI and obtain tokens that can be used to authenticate to the federated app registration.
![UAMI VM Configuration](Pictures/UAMIAttachVM.png)

## Provision the SP from Tenant A into Tenant B
In Tenant B, you create a Service Principal for the app registration from Tenant A. This allows the app to be recognized and granted access in the second tenant.
This is how cross-tenant trust is established. Tenant B must recognize the app from Tenant A to assign it roles or permissions.
![SP Provisioning](Pictures/EnterpriseApplicationProvisioning.png)
## Provision the service principal from the provider's directory to the customer's directory
Visit the following URL after replacing the client_id query string parameter with your own client ID: https://login.microsoftonline.com/organizations/oauth2/v2.0/authorize?response_type=code&response_mode=query&scope=openid&client_id=<your_client_ID>.
You can also provision the service principal into another Microsoft Entra tenant with an admin Microsoft Graph API call, an Azure PowerShell command, or an Azure CLI command.
1. Sign in with an account from the customer's directory.
1. Open the link you created with the client_id
1. On the consent screen, select Accept to provision the provider's application in the customer directory. The URL eventually redirects to microsoft.com, which still has the desired effect of provisioning the identity into the customer directory.
1. Verify the identity within the customer's Microsoft Entra tenant by going to Enterprise Applications to see the newly provisioned service principal.

## Ensure that the SP in Tenant B is connected with the correct permissions
Once the service principal exists in Tenant B, you must grant it the necessary permissions (e.g., RBAC roles, API scopes) to access resources.
Without this, the federated identity can authenticate but won’t be authorized to do anything. This step completes the trust and access configuration.

# References
- [Workload Identity Federaion with Managed Identity](https://learn.microsoft.com/en-us/entra/workload-id/workload-identity-federation-config-app-trust-managed-identity?tabs=microsoft-entra-admin-center%2Cdotnet)
- [Cross-tenant Communication](https://learn.microsoft.com/en-us/azure/architecture/patterns/cross-tenant-communication-using-multitenanted-applications)