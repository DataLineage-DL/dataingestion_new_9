# eventpipeline

Simple AWS event-driven pipeline for teaching (all CloudFormation, deployed by CodePipeline).

```
EventBridge (daily schedule)
      |
      v
PreProcessing Lambda ──starts──> Glue job (member assessment ETL)
                                      |
                       Glue finished (SUCCEEDED / FAILED)
                                      |
                                EventBridge rule
                                      |
                                      v
                                  SNS topic ──> SQS queue ──> PostProcessing Lambda
```

## Folder structure

```
eventpipeline/
├── buildspec.yml            CodeBuild steps: validate + package templates
├── main.yaml                Parent stack - joins the 5 folders below
├── pipeline/pipeline.yaml   CodePipeline (GitHub -> CodeBuild -> CloudFormation)
├── sns/sns.yaml             SNS topic
├── sqs/sqs.yaml             SQS queue + subscription to the topic
├── glue/
│   ├── glue.yaml            Glue job, IAM role, S3 data bucket
│   └── scripts/member_assessment_etl.py    PySpark code
├── lambda/
│   ├── lambda.yaml          2 Lambdas, role, SQS trigger
│   ├── pre_processing/index.py     starts the Glue job
│   └── post_processing/index.py    reads SQS messages
├── event/events.yaml        EventBridge: schedule rule + Glue-finished rule
├── sample_data/             CSV files for the Glue job (one folder per table)
└── sql/                     Source-table SQL (DDL, inserts, reference transform)
```

## How it deploys

1. You push this folder to GitHub.
2. **CodePipeline** sees the push (Source stage).
3. **CodeBuild** runs `buildspec.yml`: validates each template, then `aws cloudformation package`
   zips the Lambda folders, uploads the Glue script and writes `packaged.yaml`.
4. **CloudFormation** deploys `packaged.yaml` (Deploy stage), which creates SNS, SQS, Glue,
   Lambda and EventBridge.

## Steps

1. Create a GitHub repo and push this folder:
   ```
   cd eventpipeline
   git init && git add . && git commit -m "first commit"
   git branch -M main
   git remote add origin https://github.com/<you>/eventpipeline.git
   git push -u origin main
   ```
2. AWS Console -> Developer Tools -> Settings -> Connections -> **Create connection** (GitHub).
   Finish the authorize step so status is **Available**. Copy the connection ARN.
3. Create the pipeline (one time):
   ```
   aws cloudformation deploy --template-file pipeline/pipeline.yaml \
     --stack-name eventpipeline-pipeline --capabilities CAPABILITY_IAM \
     --parameter-overrides ConnectionArn=<arn> Repo=<you>/eventpipeline
   ```
4. Wait for the pipeline run to finish (Console -> CodePipeline). It creates stack `eventpipeline-app`.
5. Upload the sample data (bucket name = output `DataBucket` of the app stack):
   ```
   aws s3 sync sample_data/ s3://<DataBucket>/source/ --exclude "ref_*"
   ```
6. Test without waiting for the schedule:
   ```
   aws lambda invoke --function-name eventpipeline-dev-pre-processing out.json
   ```
   Then check CloudWatch logs of the post-processing Lambda for
   `Glue job: ... | state: SUCCEEDED`, and `s3://<DataBucket>/target/member_assessment/` for output.

Every later `git push` redeploys automatically.

## Resource names

Every resource name starts with the `ProjectName` parameter (default `eventpipeline-dev`):

| Resource | Name |
|---|---|
| Pre-processing Lambda | `eventpipeline-dev-pre-processing` |
| Post-processing Lambda | `eventpipeline-dev-post-processing` |
| Glue job | `eventpipeline-dev-member-assessment-etl` |
| SNS topic | `eventpipeline-dev-topic` |
| SQS queue | `eventpipeline-dev-queue` |
| EventBridge rules | `eventpipeline-dev-schedule`, `eventpipeline-dev-glue-finished` |

To create a completely new copy (for example one per student), deploy the pipeline with a
different `ProjectName` and `AppStackName`, e.g. `ProjectName=student1` `AppStackName=student1-app`.
Names must be lowercase letters, numbers and hyphens, max 30 characters.

## Teaching notes

- **Permissions**: services can only talk if allowed. See the TopicPolicy (events -> SNS),
  QueuePolicy (SNS -> SQS) and Lambda Permission (events -> Lambda).
- SQS `VisibilityTimeout` (60s) must be >= Lambda timeout (30s).
- IAM roles here use broad policies (`AmazonS3FullAccess`, `AdministratorAccess` for the
  deploy role) to keep the demo short. Tighten them for real projects.
- Clean up: delete stack `eventpipeline-app`, then `eventpipeline-pipeline`
  (empty the S3 buckets first).
