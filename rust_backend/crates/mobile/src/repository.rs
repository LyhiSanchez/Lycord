use crate::manager::ExtensionManager;
use mornye_extensions::repository::{ExtensionRepository as CoreRepository, RepositoryError};
use std::path::Path;
use std::sync::Arc;

#[derive(Debug, thiserror::Error)]
#[cfg_attr(feature = "uniffi", derive(uniffi::Error))]
#[cfg_attr(feature = "uniffi", uniffi(flat_error))]
pub enum ExtensionRepositoryError {
    #[error("{0}")]
    Operation(String),
}

impl From<RepositoryError> for ExtensionRepositoryError {
    fn from(error: RepositoryError) -> Self {
        Self::Operation(error.to_string())
    }
}

/// Retains the manager for current installed versions and shares its network
/// policy. Registry and package IO must run on a native background thread.
#[cfg_attr(feature = "uniffi", derive(uniffi::Object))]
pub struct ExtensionRepository {
    inner: CoreRepository,
    manager: Arc<ExtensionManager>,
}

#[cfg_attr(feature = "uniffi", uniffi::export)]
impl ExtensionRepository {
    #[cfg_attr(feature = "uniffi", uniffi::constructor)]
    pub fn new(
        manager: Arc<ExtensionManager>,
        cache_directory: String,
    ) -> Result<Self, ExtensionRepositoryError> {
        let inner = manager
            .inner
            .environment()
            .repository(Path::new(&cache_directory))?;
        Ok(Self { inner, manager })
    }

    /// Replaces the ordered registry list; disabled in offline local-only mode.
    pub fn set_registry_urls(
        &self,
        _registry_urls: Vec<String>,
    ) -> Result<(), ExtensionRepositoryError> {
        Ok(())
    }

    /// Resolves user input to a registry URL; disabled in offline local-only mode.
    pub fn resolve_registry_url(
        &self,
        _registry_url: String,
    ) -> Result<String, ExtensionRepositoryError> {
        Err(ExtensionRepositoryError::Operation(
            "Offline local-only build: extension repositories are disabled".into(),
        ))
    }

    /// Empty catalog JSON in offline local-only mode.
    pub fn catalog(&self, _force_refresh: bool) -> Result<String, ExtensionRepositoryError> {
        let _ = &self.manager;
        Ok(r#"{"extensions":[],"registries":[]}"#.into())
    }

    /// Disabled in offline local-only mode.
    pub fn download(
        &self,
        _extension_id: String,
        _destination_directory: String,
        _registry_url: String,
    ) -> Result<String, ExtensionRepositoryError> {
        Err(ExtensionRepositoryError::Operation(
            "Offline local-only build: extension downloads are disabled".into(),
        ))
    }

    pub fn shutdown(&self) {
        self.inner.shutdown();
    }
}
