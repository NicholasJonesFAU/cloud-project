# Static Website Hosting with CDN

1. Create an AWS account, install the AWS CLI v2, run `aws configure`.
2. `./deploy.sh` (first run takes several minutes). It prints the live URL.
   On Windows, run it in WSL or Git Bash.
3. Edit anything in `site/` and rerun `./deploy.sh` to publish changes.
4. After grading: `./deploy.sh destroy` to remove all resources.

## Auto-deploy with GitHub Actions

1. Push this folder (including `.github/`) to a GitHub repo, branch `main`.
   The first run will fail until step 3 is done. That's expected.
2. Locally: `./deploy.sh github your-username/your-repo`
3. Add the three printed values as repository **variables** (not secrets).
4. Edit `site/index.html`, commit, push. Watch it go live from the Actions tab.
