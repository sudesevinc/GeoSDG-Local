# GitHub upload guide

The project files are prepared locally, but no GitHub repository has been created or published.

## Create the repository

1. Sign in to GitHub and choose **New repository**.
2. Use a repository name such as `GeoSDG-Local`.
3. Choose Public or Private according to the instructor's instructions.
4. Do not generate a second README, license or `.gitignore`; those files are already included in this project folder.

## Push the project folder

Open a terminal in the extracted `GeoSDG-Local` folder and run:

```bash
git init
git add .
git commit -m "Prepare GeoSDG final project"
git branch -M main
git remote add origin https://github.com/YOUR-USERNAME/GeoSDG-Local.git
git push -u origin main
```

Replace `YOUR-USERNAME` with the GitHub account name and use the repository URL created on GitHub. After the first push, copy the repository URL into the course submission form or report if requested.

Do not upload passwords, access tokens, personal data or private institutional files.
