targetScope = 'resourceGroup'

@description('Lab identifier. Use one environment per participant or pair.')
@minLength(2)
@maxLength(32)
param environmentName string

@description('Explicit region supporting the selected model and Foundry Agent Service.')
param location string

@description('Object ID of the participant or group to receive Foundry User. No directory lookup is performed.')
@minLength(36)
@maxLength(36)
param principalId string

@allowed(['User', 'Group', 'ServicePrincipal'])
param principalType string = 'User'

@description('Model name. Confirm availability, lifecycle and quota before deploying.')
param modelName string

@description('Explicit model version. Change deliberately and re-run evaluations.')
param modelVersion string

@description('Agent model, selected and evaluated separately from the graph/KB model.')
param agentModelName string

@description('Explicit agent model version. Re-evaluate after changing it.')
param agentModelVersion string

@allowed(['GlobalStandard', 'DataZoneStandard', 'Standard'])
@description('GlobalStandard can process outside the resource region. Review data requirements.')
param modelSku string = 'GlobalStandard'

@minValue(1)
@maxValue(100)
@description('Capacity units per chat deployment (1 unit = 1,000 tokens/minute). 30 is plenty for one person or pair.')
param modelCapacity int = 30

@allowed(['GlobalStandard', 'DataZoneStandard', 'Standard'])
@description('Embedding deployment SKU, verified against regional availability.')
param embeddingSku string = 'DataZoneStandard'

@description('Additional approved tags. No tenant-policy exception is enabled by default.')
param extraTags object = {}

@description('Optional region for the Materials API App Service. Empty uses the main location. Set it if App Service reports no capacity.')
param apiLocation string = ''

var apiRegion = empty(apiLocation) ? location : apiLocation

@description('App Service plan SKU for the Materials API. Change it if the region reports no capacity for B1.')
@allowed(['B1', 'B2', 'S1', 'P0v3', 'P1v3'])
param apiSku string = 'B1'

var token = uniqueString(resourceGroup().id, environmentName)
var tags = union(extraTags, {
  'azd-env-name': environmentName
  workload: 'integration-rescue'
})
var foundryUserRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '53ca6127-db72-4b80-b1b0-d745d6d5456d')
var projectManagerRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'eadc314b-1a2d-4efa-be10-5d325db5065e')
var blobReaderRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '2a2b9908-6ea1-4ae2-8e65-a410df84e7d1')
var blobContributorRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'ba92f5b4-2d11-453d-a403-e96b0029c9fe')
var searchReaderRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '1407120a-92aa-4202-b7e9-c0e197c71c8f')
var searchContributorRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '8ebe5a00-799e-43f5-93ac-243d3dce84a7')
var searchServiceRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '7ca78c08-252a-4471-8644-bb5ff32d4ba0')
var cognitiveUserRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'a97b65f3-24c7-4388-baec-2e87135dc908')
var openAIUserRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd')
var readerRole = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'acdd72a7-3385-48ef-bd42-f606fba81ae7')

resource participantReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, principalId, readerRole)
  properties: {
    roleDefinitionId: readerRole
    principalId: principalId
    principalType: principalType
  }
}

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: 'strescue${token}'
  location: location
  tags: tags
  kind: 'StorageV2'
  sku: { name: 'Standard_LRS' }
  properties: {
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    publicNetworkAccess: 'Enabled'
  }
}

resource blobs 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: storage
  name: 'default'
  properties: {
    isVersioningEnabled: false
    deleteRetentionPolicy: { enabled: true, days: 7 }
    containerDeleteRetentionPolicy: { enabled: true, days: 7 }
  }
}

resource corpus 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: blobs
  name: 'corpus'
  properties: { publicAccess: 'None' }
}

resource search 'Microsoft.Search/searchServices@2025-05-01' = {
  name: 'srch-rescue-${token}'
  location: location
  tags: tags
  sku: { name: 'standard' }
  identity: { type: 'SystemAssigned' }
  properties: {
    replicaCount: 1
    partitionCount: 1
    hostingMode: 'Default'
    publicNetworkAccess: 'enabled'
    disableLocalAuth: true
    semanticSearch: 'standard'
  }
}

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'log-rescue-${token}'
  location: location
  tags: tags
  properties: {
    sku: { name: 'PerGB2018' }
    retentionInDays: 30
    workspaceCapping: { dailyQuotaGb: 1 }
  }
}

resource insights 'Microsoft.Insights/components@2020-02-02' = {
  name: 'appi-rescue-${token}'
  location: location
  kind: 'web'
  tags: tags
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: workspace.id
    RetentionInDays: 30
    IngestionMode: 'LogAnalytics'
  }
}

resource foundry 'Microsoft.CognitiveServices/accounts@2025-06-01' = {
  name: 'ai-rescue-${token}'
  location: location
  tags: tags
  kind: 'AIServices'
  sku: { name: 'S0' }
  identity: { type: 'SystemAssigned' }
  properties: {
    customSubDomainName: 'ai-rescue-${token}'
    allowProjectManagement: true
    disableLocalAuth: true
    publicNetworkAccess: 'Enabled'
  }
}

resource project 'Microsoft.CognitiveServices/accounts/projects@2025-06-01' = {
  parent: foundry
  name: 'rescue'
  location: location
  tags: tags
  identity: { type: 'SystemAssigned' }
  properties: {
    displayName: 'Integration Rescue'
    description: 'Synthetic incident investigation with Foundry IQ, Toolboxes and learner-built entity graphs.'
  }
  dependsOn: [agentModel]
}

resource model 'Microsoft.CognitiveServices/accounts/deployments@2025-06-01' = {
  parent: foundry
  name: 'rescue-chat'
  sku: {
    name: modelSku
    capacity: modelCapacity
  }
  properties: {
    model: {
      format: 'OpenAI'
      name: modelName
      version: modelVersion
    }
    versionUpgradeOption: 'NoAutoUpgrade'
  }
}

resource participantRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(foundry.id, principalId, foundryUserRole)
  scope: foundry
  properties: {
    roleDefinitionId: foundryUserRole
    principalId: principalId
    principalType: principalType
  }
}

resource participantProjectManager 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(foundry.id, principalId, projectManagerRole)
  scope: foundry
  properties: {
    roleDefinitionId: projectManagerRole
    principalId: principalId
    principalType: principalType
  }
}

resource embedding 'Microsoft.CognitiveServices/accounts/deployments@2025-06-01' = {
  parent: foundry
  name: 'rescue-embedding'
  sku: { name: embeddingSku, capacity: 1 }
  properties: {
    model: { format: 'OpenAI', name: 'text-embedding-3-small', version: '1' }
    versionUpgradeOption: 'NoAutoUpgrade'
  }
  dependsOn: [model]
}

resource agentModel 'Microsoft.CognitiveServices/accounts/deployments@2025-06-01' = {
  parent: foundry
  name: 'rescue-review'
  sku: { name: modelSku, capacity: modelCapacity }
  properties: {
    model: { format: 'OpenAI', name: agentModelName, version: agentModelVersion }
    versionUpgradeOption: 'NoAutoUpgrade'
    raiPolicyName: 'Microsoft.DefaultV2'
  }
  dependsOn: [embedding]
}

resource searchModelRoles 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for role in [cognitiveUserRole, openAIUserRole]: {
  name: guid(foundry.id, search.id, role)
  scope: foundry
  properties: {
    roleDefinitionId: role
    principalId: search.identity.principalId
    principalType: 'ServicePrincipal'
  }
}]

resource searchStorageRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(storage.id, search.id, blobReaderRole)
  scope: storage
  properties: {
    roleDefinitionId: blobReaderRole
    principalId: search.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource participantStorageRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(storage.id, principalId, blobContributorRole)
  scope: storage
  properties: {
    roleDefinitionId: blobContributorRole
    principalId: principalId
    principalType: principalType
  }
}

resource participantSearchRoles 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for role in [searchContributorRole, searchServiceRole]: {
  name: guid(search.id, principalId, role)
  scope: search
  properties: {
    roleDefinitionId: role
    principalId: principalId
    principalType: principalType
  }
}]

resource projectSearchRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(search.id, project.id, searchReaderRole)
  scope: search
  properties: {
    roleDefinitionId: searchReaderRole
    principalId: project.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource projectRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(foundry.id, project.id, foundryUserRole)
  scope: foundry
  properties: {
    roleDefinitionId: foundryUserRole
    principalId: project.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

resource appPlan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: 'plan-rescue-${token}'
  location: apiRegion
  tags: tags
  kind: 'linux'
  sku: {
    name: apiSku
  }
  properties: {
    reserved: true
  }
}

resource materialsApi 'Microsoft.Web/sites@2023-12-01' = {
  name: 'app-materials-${token}'
  location: apiRegion
  tags: union(tags, {
    'azd-service-name': 'materials-api'
  })
  kind: 'app,linux'
  properties: {
    serverFarmId: appPlan.id
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: 'PYTHON|3.12'
      appCommandLine: 'python app.py'
      minTlsVersion: '1.2'
      appSettings: [
        {
          name: 'PORT'
          value: '8000'
        }
        {
          name: 'SCM_DO_BUILD_DURING_DEPLOYMENT'
          value: 'false'
        }
      ]
    }
  }
}

output AZURE_RESOURCE_GROUP string = resourceGroup().name
output AZURE_SUBSCRIPTION_ID string = subscription().subscriptionId
output RESCUE_ENVIRONMENT string = environmentName
output FOUNDRY_ACCOUNT_RESOURCE_ID string = foundry.id
output FOUNDRY_PROJECT_RESOURCE_ID string = project.id
output FOUNDRY_MODEL_DEPLOYMENT_NAME string = model.name
output FOUNDRY_MODEL_NAME string = modelName
output FOUNDRY_AGENT_MODEL_DEPLOYMENT_NAME string = agentModel.name
output FOUNDRY_MODEL_ENDPOINT string = 'https://${foundry.name}.openai.azure.com'
output EMBEDDING_DEPLOYMENT_NAME string = embedding.name
output SEARCH_ENDPOINT string = 'https://${search.name}.search.windows.net'
output SEARCH_RESOURCE_ID string = search.id
output STORAGE_ACCOUNT_RESOURCE_ID string = storage.id
output STORAGE_BLOB_ENDPOINT string = storage.properties.primaryEndpoints.blob
output STORAGE_CONTAINER_NAME string = corpus.name
output FOUNDRY_PROJECT_ENDPOINT string = project.properties.endpoints['AI Foundry API']
output APPLICATIONINSIGHTS_CONNECTION_STRING string = insights.properties.ConnectionString
output APPLICATIONINSIGHTS_RESOURCE_ID string = insights.id
output MATERIALS_API_URL string = 'https://${materialsApi.properties.defaultHostName}'
output WORKSHOP_RESOURCE_IDS array = [
  appPlan.id
  materialsApi.id
  participantReader.id
  storage.id
  search.id
  embedding.id
  agentModel.id
  participantProjectManager.id
  searchStorageRole.id
  participantStorageRole.id
  projectSearchRole.id
  searchModelRoles[0].id
  searchModelRoles[1].id
  participantSearchRoles[0].id
  participantSearchRoles[1].id
  participantRole.id
  projectRole.id
  model.id
  project.id
  foundry.id
  insights.id
  workspace.id
]
