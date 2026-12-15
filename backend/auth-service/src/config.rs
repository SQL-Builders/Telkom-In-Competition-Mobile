use std::env;

#[derive(Clone)]
pub struct Config {
    pub database_url: String,
    pub jwt_secret: String,
    pub access_token_ttl_seconds: i64,
    pub refresh_token_ttl_days: i64,
    pub reset_token_ttl_minutes: i64,
    pub admin_bootstrap_email: Option<String>,
    pub admin_bootstrap_password: Option<String>,
    pub bind_addr: String,
}

impl Config {
    pub fn from_env() -> Result<Self, String> {
        let database_url = required_env("DATABASE_URL")?;
        let jwt_secret = required_env("JWT_SECRET")?;
        if jwt_secret.len() < 32 {
            return Err("JWT_SECRET must be at least 32 characters".to_string());
        }

        let access_token_ttl_seconds = parse_env_i64("ACCESS_TOKEN_TTL_SECONDS", 900)?;
        let refresh_token_ttl_days = parse_env_i64("REFRESH_TOKEN_TTL_DAYS", 30)?;
        let reset_token_ttl_minutes = parse_env_i64("RESET_TOKEN_TTL_MINUTES", 30)?;
        let admin_bootstrap_email = optional_env("ADMIN_BOOTSTRAP_EMAIL");
        let admin_bootstrap_password = optional_env("ADMIN_BOOTSTRAP_PASSWORD");
        let bind_addr = env::var("BIND_ADDR").unwrap_or_else(|_| "0.0.0.0:4000".to_string());

        Ok(Self {
            database_url,
            jwt_secret,
            access_token_ttl_seconds,
            refresh_token_ttl_days,
            reset_token_ttl_minutes,
            admin_bootstrap_email,
            admin_bootstrap_password,
            bind_addr,
        })
    }
}

fn required_env(name: &str) -> Result<String, String> {
    match env::var(name) {
        Ok(v) if !v.trim().is_empty() => Ok(v),
        _ => Err(format!("Missing required environment variable: {name}")),
    }
}

fn optional_env(name: &str) -> Option<String> {
    env::var(name)
        .ok()
        .map(|v| v.trim().to_string())
        .filter(|v| !v.is_empty())
}

fn parse_env_i64(name: &str, default: i64) -> Result<i64, String> {
    match env::var(name) {
        Ok(v) if !v.trim().is_empty() => v
            .parse::<i64>()
            .map_err(|_| format!("Invalid integer for {name}")),
        _ => Ok(default),
    }
}
