terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "demo" {
  name     = "rg-iac-security-demo"
  location = "eastus"
}

# Storage account hardened
resource "azurerm_storage_account" "demo" {
  #checkov:skip=CKV_AZURE_206:Demo environment, LRS accepted to reduce cost
  #checkov:skip=CKV2_AZURE_1:No critical data, Microsoft-managed keys accepted
  #checkov:skip=CKV_AZURE_33:Queue service not used
  #checkov:skip=CKV2_AZURE_33:Public access disabled, private endpoint planned as future improvement
  name                            = "stiacsecdemo001"
  resource_group_name             = azurerm_resource_group.demo.name
  location                        = azurerm_resource_group.demo.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false
  public_network_access_enabled   = false
  shared_access_key_enabled       = false

  blob_properties {
    delete_retention_policy {
      days = 7
    }
    container_delete_retention_policy {
      days = 7
    }
  }

  sas_policy {
    expiration_period = "01.00:00:00"
  }
}

# Key Vault hardened: purge protection and private network only
resource "azurerm_key_vault" "demo" {
  #checkov:skip=CKV2_AZURE_32:Public access disabled, private endpoint planned as future improvement
  name                          = "kv-iac-sec-demo-001"
  location                      = azurerm_resource_group.demo.location
  resource_group_name           = azurerm_resource_group.demo.name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = "standard"
  purge_protection_enabled      = true
  soft_delete_retention_days    = 90
  public_network_access_enabled = false

  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
  }
}

# NSG: SSH only from the internal admin subnet, no RDP
resource "azurerm_network_security_group" "demo" {
  name                = "nsg-iac-security-demo"
  location            = azurerm_resource_group.demo.location
  resource_group_name = azurerm_resource_group.demo.name

  security_rule {
    name                       = "allow-ssh-from-admin-subnet"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "10.0.1.0/24"
    destination_address_prefix = "*"
  }
}
