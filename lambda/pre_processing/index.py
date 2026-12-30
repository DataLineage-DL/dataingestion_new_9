import os
import boto3

glue = boto3.client("glue")


def handler(event, context):
    """Called by EventBridge on a schedule. Starts the Glue job."""
    print("Pre-processing started. Event:", event)
    run = glue.start_job_run(JobName=os.environ["GLUE_JOB_NAME"])
    print("Glue job started, run id:", run["JobRunId"])
    print('im preprocessing')
    return {"JobRunId": run["JobRunId"]}
