"""
Glue job: build the member assessment target table.

Reads  : s3://<bucket>/source/<table>/*.csv   (see sample_data/ folder)
Writes : s3://<bucket>/target/member_assessment/  (parquet)

Rules
  1. name        -> trim + initcap, "First Middle Last"
  2. ids         -> xref row with is_current = 'Y'
  3. address     -> primary address (else latest)
  4. phone       -> primary phone, digits only, last 10 digits
  5. assessment  -> latest assessment, code mapped to text
                    no assessment -> NOT_STARTED, unknown code -> UNKNOWN
  6. dob is null -> row rejected
"""
import sys
from awsglue.utils import getResolvedOptions
from awsglue.context import GlueContext
from pyspark.context import SparkContext
from pyspark.sql import functions as F
from pyspark.sql.window import Window

args = getResolvedOptions(sys.argv, ["bucket"])
bucket = args["bucket"]
spark = GlueContext(SparkContext.getOrCreate()).spark_session


def read(table):
    return spark.read.option("header", True).csv(f"s3://{bucket}/source/{table}/")


def latest(df, order_cols):
    """Keep one row per member_id (first by order_cols)."""
    w = Window.partitionBy("member_id").orderBy(*order_cols)
    print(w)
    return df.withColumn("rn", F.row_number().over(w)).filter("rn = 1").drop("rn")


member = read("src_member")
xref = read("src_member_id_xref").filter(F.col("is_current") == "Y")
addr = read("src_member_address")
phone = read("src_member_phone")
assess = read("src_assessment")

# 3. address
addr = latest(addr, [F.when(F.col("is_primary") == "Y", 0).otherwise(1), F.col("updated_ts").desc()])
addr = addr.withColumn(
    "address",
    F.concat_ws(", ", "address_line1", "address_line2", "city", F.concat_ws(" ", "state", "zip_code")),
)

# 4. phone
phone = latest(phone, [F.when(F.col("is_primary") == "Y", 0).otherwise(1), F.col("updated_ts").desc()])
phone = phone.withColumn("phone_number", F.expr("right(regexp_replace(phone_number, '[^0-9]', ''), 10)"))

# 5. assessment status
assess = latest(assess, [F.col("updated_ts").desc()])
status = (
    F.when(F.col("status_code") == "NS", "NOT_STARTED")
    .when(F.col("status_code") == "IP", "IN_PROGRESS")
    .when(F.col("status_code") == "CP", "COMPLETED")
    .when(F.col("status_code") == "EX", "EXPIRED")
    .when(F.col("status_code") == "RF", "REFUSED")
    .otherwise("UNKNOWN")
)
assess = assess.withColumn("assessment_status", status).select("member_id", "assessment_status")

# 1. name
member = member.withColumn(
    "member_name",
    F.initcap(F.concat_ws(" ", F.trim("first_name"), F.trim("middle_name"), F.trim("last_name"))),
)

result = (
    member.join(xref.select("member_id", "external_mem_id", "internal_mem_id"), "member_id", "left")
    .join(addr.select("member_id", "address"), "member_id", "left")
    .join(phone.select("member_id", "phone_number"), "member_id", "left")
    .join(assess, "member_id", "left")
    .withColumn("assessment_status", F.coalesce("assessment_status", F.lit("NOT_STARTED")))
    .withColumn("dob", F.to_date("dob"))
    .withColumn("etl_load_ts", F.current_timestamp())
)

good = result.filter(F.col("dob").isNotNull()).select(
    "member_id", "external_mem_id", "internal_mem_id", "member_name",
    "dob", "address", "phone_number", "assessment_status", "etl_load_ts",
)
bad = result.filter(F.col("dob").isNull()).select("member_id").withColumn("reject_reason", F.lit("DOB is NULL"))

good.write.mode("overwrite").parquet(f"s3://{bucket}/target/member_assessment/")
bad.write.mode("overwrite").parquet(f"s3://{bucket}/target/member_assessment_reject/")
print("done: good rows =", good.count(), "| rejected =", bad.count())
