//! Mobile `ExtensionManager` object: install and lifecycle, downloads, post-processing, metadata
//! search, provider calls and priorities, URL handlers, and pending auth.

use crate::cancellation::RequestLease;
use crate::extensions::ExtensionEnvironment;
use mornye_extensions::RuntimeLimits;
use mornye_extensions::backend::Backend as CoreManager;
use mornye_extensions::manager::ManagerError;
use std::path::Path;
use std::sync::Arc;

#[derive(Debug, thiserror::Error)]
#[cfg_attr(feature = "uniffi", derive(uniffi::Error))]
#[cfg_attr(feature = "uniffi", uniffi(flat_error))]
pub enum ExtensionManagerError {
    #[error("{0}")]
    Operation(String),
}

impl From<ManagerError> for ExtensionManagerError {
    fn from(error: ManagerError) -> Self {
        Self::Operation(error.to_string())
    }
}

/// Owns installed source, data, and JavaScript workers. Use a background native
/// thread for operations that read packages or run extension code.
#[cfg_attr(feature = "uniffi", derive(uniffi::Object))]
pub struct ExtensionManager {
    pub(crate) inner: CoreManager,
}

#[cfg_attr(feature = "uniffi", uniffi::export)]
impl ExtensionManager {
    #[cfg_attr(feature = "uniffi", uniffi::constructor)]
    pub fn new(
        source_directory: String,
        data_directory: String,
        master_key: String,
        app_version: String,
        timeout_ms: u64,
    ) -> Result<Self, ExtensionManagerError> {
        Self::with_lyrics_settings(
            source_directory,
            data_directory,
            master_key,
            app_version,
            timeout_ms,
            "[]".into(),
            "{}".into(),
        )
    }

    #[cfg_attr(feature = "uniffi", uniffi::constructor)]
    pub fn with_lyrics_settings(
        source_directory: String,
        data_directory: String,
        master_key: String,
        app_version: String,
        timeout_ms: u64,
        providers_json: String,
        options_json: String,
    ) -> Result<Self, ExtensionManagerError> {
        let key = zeroize::Zeroizing::new(master_key);
        let limits = RuntimeLimits {
            timeout_ms: if timeout_ms == 0 { 30_000 } else { timeout_ms },
            ..RuntimeLimits::default()
        };
        Ok(Self {
            inner: CoreManager::with_lyrics_settings(
                Path::new(&source_directory),
                Path::new(&data_directory),
                &key,
                &app_version,
                limits,
                &providers_json,
                &options_json,
            )?,
        })
    }

    pub fn environment(&self) -> Arc<ExtensionEnvironment> {
        Arc::new(ExtensionEnvironment {
            inner: self.inner.environment(),
        })
    }

    pub fn install(&self, _package_path: String) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: extension installation is disabled".into(),
        ))
    }

    pub fn upgrade(&self, _package_path: String) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: extension upgrades are disabled".into(),
        ))
    }

    pub fn check_upgrade(&self, _package_path: String) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: extension upgrades are disabled".into(),
        ))
    }

    pub fn installed(&self) -> Result<String, ExtensionManagerError> {
        Ok("[]".into())
    }

    pub fn load_all(&self) -> Result<String, ExtensionManagerError> {
        Ok("[]".into())
    }

    pub fn set_enabled(
        &self,
        _extension_id: String,
        _enabled: bool,
    ) -> Result<(), ExtensionManagerError> {
        Ok(())
    }

    pub fn initialize(
        &self,
        _extension_id: String,
        _settings_json: String,
    ) -> Result<(), ExtensionManagerError> {
        Ok(())
    }

    pub fn cleanup(&self, extension_id: String) -> Result<(), ExtensionManagerError> {
        let _ = self.inner.cleanup(&extension_id);
        Ok(())
    }

    pub fn update_settings(
        &self,
        _extension_id: String,
        _settings_json: String,
    ) -> Result<(), ExtensionManagerError> {
        Ok(())
    }

    pub fn download_by_strategy(
        &self,
        _request_json: String,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: music downloads are disabled".into(),
        ))
    }

    pub fn check_extension_health_json(
        &self,
        _extension_id: String,
    ) -> Result<String, ExtensionManagerError> {
        Ok(r#"{"status":"offline","message":"Offline local-only build"}"#.into())
    }

    pub fn download(
        &self,
        _extension_id: String,
        _request_json: String,
        _resolution_timeout_ms: u64,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: music downloads are disabled".into(),
        ))
    }

    pub fn release_memory(&self, under_pressure: bool) -> Result<(), ExtensionManagerError> {
        self.inner
            .release_memory(under_pressure)
            .map_err(ExtensionManagerError::Operation)
    }

    pub fn post_process(
        &self,
        _extension_id: String,
        _input_json: String,
        _metadata_json: String,
        _hook_id: String,
        _timeout_ms: u64,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: extension post-processing is disabled".into(),
        ))
    }

    pub fn run_post_processing(
        &self,
        input_json: String,
        _metadata_json: String,
        _timeout_ms: u64,
    ) -> Result<String, ExtensionManagerError> {
        Ok(input_json)
    }

    pub fn search_metadata_provider(
        &self,
        _extension_id: String,
        _query: String,
        _limit: i64,
        _timeout_ms: u64,
    ) -> Result<String, ExtensionManagerError> {
        Ok("[]".into())
    }

    pub fn search_metadata_providers(
        &self,
        _query: String,
        _limit: i64,
        _include_extensions: bool,
        _item_id: String,
        _timeout_ms: u64,
    ) -> Result<String, ExtensionManagerError> {
        Ok("[]".into())
    }

    pub fn invoke_action(
        &self,
        _extension_id: String,
        _action: String,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: extension actions are disabled".into(),
        ))
    }

    pub fn call(
        &self,
        _extension_id: String,
        _method: String,
        _arguments_json: String,
        _lease: Option<Arc<RequestLease>>,
        _timeout_ms: u64,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: extension calls are disabled".into(),
        ))
    }

    pub fn provider_call(
        &self,
        _extension_id: String,
        _method: String,
        _arguments_json: String,
        _lease: Option<Arc<RequestLease>>,
        _timeout_ms: u64,
    ) -> Result<String, ExtensionManagerError> {
        Err(ExtensionManagerError::Operation(
            "Offline local-only build: remote provider calls are disabled".into(),
        ))
    }

    pub fn set_provider_priority(
        &self,
        _kind: String,
        _ids: Vec<String>,
    ) -> Result<(), ExtensionManagerError> {
        Ok(())
    }

    pub fn set_fallback_providers(
        &self,
        _ids: Option<Vec<String>>,
    ) -> Result<(), ExtensionManagerError> {
        Ok(())
    }

    pub fn provider_priorities(&self) -> Result<String, ExtensionManagerError> {
        Ok(r#"{"download":[],"metadata":[]}"#.into())
    }

    pub fn find_url_handler(&self, _url: String) -> Result<Option<String>, ExtensionManagerError> {
        Ok(None)
    }

    pub fn get_extension_pending_auth_json(
        &self,
        _extension_id: String,
    ) -> Result<String, ExtensionManagerError> {
        Ok("null".into())
    }

    pub fn remove(&self, _extension_id: String) -> Result<(), ExtensionManagerError> {
        Ok(())
    }

    pub fn shutdown(&self) {
        self.inner.shutdown();
    }
}
