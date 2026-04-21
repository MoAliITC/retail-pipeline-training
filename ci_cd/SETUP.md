# Day 5 — Jenkins setup cheat-sheet

## 1. Run Jenkins locally
```bash
docker run -d --name jenkins \
  -p 8080:8080 -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v /var/run/docker.sock:/var/run/docker.sock \
  jenkins/jenkins:lts
```
Grab the initial admin password:
```bash
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
```
Open http://localhost:8080 → install suggested plugins → create admin user.

## 2. Extra plugins to install
- Docker Pipeline
- Git
- Pipeline: Multibranch
- Credentials Binding

## 3. Add Snowflake credentials
**Manage Jenkins → Credentials → (global) → Add Credentials.** Add three "Secret text" items with these exact IDs:

| ID                   | Value                                     |
|----------------------|-------------------------------------------|
| `snowflake-account`  | e.g. `xy12345.us-east-1`                  |
| `snowflake-user`     | e.g. `JENKINS_SVC`                        |
| `snowflake-password` | service-account password                  |

> **Production tip:** use a dedicated Snowflake service user with the `TRANSFORMER` role, not your personal user. Rotate the password on a schedule.

## 4. Create the pipeline job
1. **New Item → Multibranch Pipeline**, name it `retail-analytics`.
2. **Branch Sources → Git**, paste your repo URL + a GitHub PAT credential.
3. **Build Configuration → by Jenkinsfile**, path: `ci_cd/Jenkinsfile`.
4. Save. Jenkins scans the repo and kicks off one build per branch.

## 5. Prove it end-to-end
1. On a feature branch, break a model (e.g. add `WHERE 1 = 0` to `fct_orders.sql`).
2. Push. Jenkins runs the `CI build (ephemeral schema)` stage — `dbt test` fails on relationships → ❌ red build.
3. Fix the model, push again → ✅ green build.
4. Merge to `main` → the `Deploy to PROD` stage runs and updates `RETAIL_DB.PROD`.
5. Open Snowsight and confirm the mart tables updated.

## 6. Teaching points
- **Why a CI schema?** PR builds must not touch prod data. We build into a throwaway schema named after the branch, then drop it.
- **Why `dbt build`?** It runs `seed`, `run`, and `test` in one DAG-ordered pass — ideal for CI.
- **Why service accounts?** Auditable, rotatable, not tied to any human.
- **What would you add next?** Slim CI (`--select state:modified+`), Slack notifications, environment-specific approvals, Snowflake resource monitors.
