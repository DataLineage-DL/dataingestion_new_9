import json


def handler(event, context):
    """Called by SQS. Each message is the 'Glue Job State Change' event."""
    for record in event["Records"]:
        msg = json.loads(record["body"])
        detail = msg.get("detail", {})
        print("Glue job:", detail.get("jobName"), "| state:", detail.get("state"))
        # TODO: add your post-processing logic here
        # (for example: send an email, update a table, start another job)
    return "done"
