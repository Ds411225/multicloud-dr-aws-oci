terraform {
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 6.20"
    }
  }
}

data "oci_objectstorage_namespace" "this" {
  compartment_id = var.compartment_id
}

# Cópia dos backups na OCI: se a AWS inteira cair, o restore não depende dela.
resource "oci_objectstorage_bucket" "backup" {
  compartment_id        = var.compartment_id
  namespace             = data.oci_objectstorage_namespace.this.namespace
  name                  = var.bucket_name
  access_type           = "NoPublicAccess"
  versioning            = "Enabled"
  kms_key_id            = var.kms_key_id
  object_events_enabled = true
  freeform_tags         = var.tags

  retention_rules {
    display_name = "backups-imutaveis"
    duration {
      time_amount = var.retention_days
      time_unit   = "DAYS"
    }
  }
}

resource "oci_objectstorage_object_lifecycle_policy" "backup" {
  namespace = data.oci_objectstorage_namespace.this.namespace
  bucket    = oci_objectstorage_bucket.backup.name

  rules {
    name        = "expirar-versoes-antigas"
    action      = "DELETE"
    is_enabled  = true
    target      = "previous-object-versions"
    time_amount = var.retention_days * 2
    time_unit   = "DAYS"
  }
}
