# nalinh.com

Source and infrastructure for [nalinh.com](https://nalinh.com), the personal site of Nalin Hettiarachchi.

The site is one static page: plain HTML and CSS, SVG diagrams, no JavaScript, no build step and no
third-party requests. The interesting part of this repository is how it is hosted: a private S3 bucket
behind CloudFront, defined in Terraform, and deployed by GitHub Actions without any stored AWS keys.

## Architecture

```mermaid
flowchart LR
    visitor([Visitor])
    dev([Push to main])

    subgraph github [GitHub]
        actions[GitHub Actions<br/>deploy workflow]
    end

    subgraph aws [AWS]
        r53[Route 53<br/>nalinh.com and www]
        cf[CloudFront<br/>TLS, redirects,<br/>security headers]
        acm[ACM certificate]
        s3[(S3 bucket<br/>private)]
        sts[STS]
        role[IAM deploy role]
    end

    visitor -- DNS --> r53
    visitor -- HTTPS --> cf
    acm -. certificate .-> cf
    cf -- origin access control --> s3

    dev --> actions
    actions -- OIDC token --> sts
    sts -- temporary credentials --> role
    role -- sync files --> s3
    role -- invalidate --> cf
```

### Serving a request

1. **Route 53** resolves `nalinh.com` and `www.nalinh.com` to the CloudFront distribution, over IPv4 and IPv6.
2. **CloudFront** terminates TLS (1.2 or later, HTTP/2 and HTTP/3) with a certificate from **ACM**. It
   redirects HTTP to HTTPS, and a CloudFront Function redirects `www` to the apex with a 301.
3. CloudFront reads the file from a **private S3 bucket** through origin access control. The bucket
   blocks all public access, and its policy admits only this one distribution.
4. A response headers policy adds HSTS, a content security policy, `X-Frame-Options` and
   `X-Content-Type-Options` to every response.

### Deploying a change

1. A push to `main` that touches `site/` starts the [deploy workflow](.github/workflows/deploy.yml).
2. The job asks GitHub for a short-lived OpenID Connect token and exchanges it with **AWS STS** for
   temporary credentials on the deploy role.
3. It syncs `site/` to the bucket, invalidates the distribution, waits for the invalidation to finish,
   and fails the run if the live site does not answer.

## Design decisions

**No access keys anywhere.** The repository has no AWS secrets. The only GitHub setting is one variable
that holds the role's ARN. Credentials exist for the length of one job and cannot be leaked from the
repository, because they are never in it.

**The deploy role trusts one branch of one repository.** The trust policy matches the token's subject
exactly, with no wildcard, so pull requests, forks, tags and other branches are refused. The subject
includes GitHub's numeric account and repository IDs, so a repository that was renamed or recreated
under the same name would be refused too.

**The deploy role can do two things.** It can sync objects in the site bucket and invalidate the site
distribution. It cannot read Terraform state, change infrastructure or touch anything else in the account.

**The bucket is not a website.** S3 static website hosting needs a public bucket and serves plain HTTP.
Here the bucket stays private and CloudFront is the only way in.

**A strict content security policy.** The page has no scripts, fonts or external requests, so the policy
denies everything except the site's own images and its inline stylesheet. Anything injected into the
page would not load.

**Infrastructure changes are applied by hand, on purpose.** Only content deploys are automated. A role
that could apply Terraform from CI would need broad IAM, CloudFront and Route 53 permissions, which is
a poor trade for a site whose infrastructure rarely changes.

**Three small Terraform stacks, not one.** The state bucket, the site and the deploy role change at
different times and for different reasons, so each has its own state file. The deploy role reads the
bucket and distribution from the site stack's outputs, so nothing is copied by hand.

**Caching follows the content.** HTML is revalidated on every visit, so an edit shows at once. Images are
cached for a day. Each deploy also invalidates CloudFront.

## A problem worth recording

The first deploy failed at sign-in with `Not authorized to perform sts:AssumeRoleWithWebIdentity`.
The trust policy expected the subject `repo:OWNER/REPO:ref:refs/heads/main`, the format most examples
show. CloudTrail recorded the denied calls along with the subject GitHub had actually sent:
`repo:OWNER@OWNER_ID/REPO@REPO_ID:ref:refs/heads/main`. Matching that full subject fixed the deploy,
and it is the stricter check, so it stayed. See the [trust policy](infra/deploy-role/main.tf).

## Repository layout

```
site/                the website, uploaded as-is
.github/workflows/   deploy workflow: sign in, sync, invalidate, check
infra/bootstrap/     Terraform state bucket: private, versioned, encrypted, TLS only
infra/site/          site bucket, certificate, CloudFront distribution and DNS records
infra/deploy-role/   IAM role that GitHub Actions assumes through OpenID Connect
```

## Rebuilding it

This needs Terraform 1.10 or later, AWS credentials for the target account, a Route 53 hosted zone for
the domain, and a GitHub OIDC provider in the account. Bucket names, the domain and the repository are
variables in each stack.

1. `infra/bootstrap`: create the state bucket. The stack stores its own state there, so the first run
   starts with local state and then migrates. The steps are in [backend.tf](infra/bootstrap/backend.tf).
2. `infra/site`: `terraform init && terraform apply`. Certificate validation and the distribution take a
   few minutes.
3. `infra/deploy-role`: `terraform init && terraform apply`, then set the `role_arn` output as the
   `AWS_DEPLOY_ROLE_ARN` repository variable in GitHub.
4. Push a change under `site/`, or run the workflow by hand.

## Cost

Close to nothing. The site is about 280 KB, so S3 storage and requests come to under a cent a month.
The certificate is free, and CloudFront stays inside its free allowance at this traffic. The fixed
costs are the Route 53 hosted zone at $0.50 a month and the domain registration.

## Possible next steps

- A custom 404 page. Unknown paths return a correct 404 status but show the default S3 error.
- A pull request check that runs `terraform fmt`, `terraform validate` and a plan with a read-only role.
- CloudFront access logs, if traffic numbers become useful.
