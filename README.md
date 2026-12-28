# nalinh.com

Source and infrastructure for [nalinh.com](https://nalinh.com), the personal site of Nalin Hettiarachchi.

The site is a single static page: plain HTML and CSS, SVG diagrams, no JavaScript, no build step and no
third-party requests. This repository is being built in small steps, one pull-sized change at a time, so
the history shows how the hosting was put together.

## Planned architecture

- **Amazon S3** holds the files in a private bucket. Nothing is served from S3 directly.
- **Amazon CloudFront** serves the site over HTTPS and reads the bucket through origin access control.
- **AWS Certificate Manager** provides the certificate for `nalinh.com` and `www.nalinh.com`.
- **Amazon Route 53** hosts the DNS zone.
- **Terraform** defines all of the above, with remote state in a separate private bucket.
- **GitHub Actions** deploys on every push to `main`. It signs in to AWS with OpenID Connect, so the
  repository stores no access keys. The deploy role can write to this one bucket and invalidate this one
  distribution, and can be assumed only from this repository's `main` branch.

## Roadmap

- [x] Repository scaffold
- [x] Site content in `site/`
- [x] Terraform: remote state
- [x] Terraform: bucket, certificate, distribution and DNS
- [x] Terraform: deploy role for GitHub Actions
- [x] GitHub Actions: deploy workflow
- [ ] Architecture write-up and diagram

## Layout

```
site/              the website, uploaded as-is
.github/workflows/ GitHub Actions workflow that uploads site/ and invalidates CloudFront
infra/bootstrap/   Terraform for the state bucket (private, versioned, encrypted, TLS only)
infra/site/        Terraform for the site bucket, certificate, CloudFront distribution and DNS records
infra/deploy-role/ Terraform for the IAM role that GitHub Actions assumes through OpenID Connect
```
