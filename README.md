# Redmine Project Webhook

Send HTTP webhooks when a project is **created** or **updated** in Redmine.

This plugin is designed for integration with automation tools such as **n8n**, CI/CD systems, or internal provisioning services.

---

## Supported Versions

- **Redmine:** 6.x  
- **Ruby:** 3.2  
- **Rails:** 7.2  

---

## Installation

1. Copy the plugin directory into the Redmine `plugins/` folder:

   ```bash
   cp -r redmine_project_webhook /path/to/redmine/plugins/
   ```

2. Restart Redmine:

   ```bash
   systemctl restart redmine
   ```

3. Create the webhook URL configuration file:

   ```bash
   sudo vi /path/to/redmine/webhook_list.txt
   ```

---

## Webhook URL Configuration

The plugin reads webhook endpoints from:

```
/path/to/redmine/webhook_list.txt
```

### Supported Format

- **Comma-separated or newline-separated URLs**
- **Comments starting with `#` are ignored**
- **Whitespace is ignored**

### Example

```
# Project webhook endpoints
http://localhost:5678/webhook/abc
http://10.0.0.5:8080/hook/project, http://10.0.0.6:9000/project-hook
```

---

## Webhook Events

### Project Created

Triggered after a project is successfully created and committed to the database.

### Project Updated

Triggered after a project update is committed.

---

## Payload Structure

Example JSON payload:

```json
{
  "event": "project.created",
  "timestamp": "2026-02-10T12:00:00Z",
  "project": {
    "id": 1,
    "identifier": "sample-project",
    "name": "Sample Project",
    "description": "...",
    "homepage": null,
    "status": 1,
    "is_public": true,
    "parent_id": null,
    "created_on": "2026-02-10T11:59:00Z",
    "updated_on": "2026-02-10T12:00:00Z"
  },
  "actor": {
    "id": 5,
    "login": "admin",
    "name": "Administrator"
  },
  "changes": null
}
```

---

## Environment Variables (Optional)

You may override default behavior using environment variables:

| Variable | Description | Default |
|----------|-------------|---------|
| `PROJECT_WEBHOOK_URLS_FILE` | Path to webhook URL list file | `/path/to/redmine/webhook_list.txt` |
| `PROJECT_WEBHOOK_TOKEN` | Authorization Bearer token sent to all endpoints | _none_ |
| `PROJECT_WEBHOOK_OPEN_TIMEOUT` | HTTP open timeout (seconds) | `3` |
| `PROJECT_WEBHOOK_READ_TIMEOUT` | HTTP read timeout (seconds) | `8` |

---

## Logging & Troubleshooting

Check Redmine logs for webhook delivery issues:

```bash
tail -f /path/to/redmine/log/production.log
```

Or systemd logs:

```bash
journalctl -u redmine -f
```

Look for log entries containing:

```
project_webhook
```

---

## Security Notes

- Ensure the webhook URL file is **readable only by the Redmine service user**.
- Only **HTTP/HTTPS URLs** are accepted to reduce SSRF risk.
- Consider using **Bearer tokens** or internal network restrictions.

