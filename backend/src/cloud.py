import json
from urllib.parse import urlparse

import boto3
from botocore.exceptions import ClientError
from fastapi import HTTPException, status
from .config import settings


def get_s3_client():
    if settings.testing:
        return
    with open(settings.s3_credentials, "r", encoding="utf-8") as f:
        s3_credentials = json.load(f)

    s3_client = boto3.client(
        service_name="s3",
        region_name=s3_credentials["region"],
        use_ssl=True,
        endpoint_url=s3_credentials["endpoint_url"],
        aws_access_key_id=s3_credentials["access_key_id"],
        aws_secret_access_key=s3_credentials["secret_access_key"],
    )
    return s3_client, s3_credentials["bucket_name"]


def generate_s3_signed_url(object_name: str):
    if settings.testing:
        return
    s3_client, bucket_name = get_s3_client()
    # Generate a presigned URL for the S3 object
    fields = {
        "acl": "public-read",  # TODO: parameterize, most files should be private
        "Cache-Control": "nocache",  # check options https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/Expiration.html
        "Content-Type": "image/jpeg",
    }
    conditions = [
        {"key": object_name},
        {"acl": "public-read"},
        {"Cache-Control": "nocache"},
        {"Content-Type": "image/jpeg"},
    ]
    expiration = 120  # Max two minutes to start upload
    try:
        response = s3_client.generate_presigned_post(
            Bucket=bucket_name,
            Key=object_name,
            Fields=fields,
            Conditions=conditions,
            ExpiresIn=expiration,
        )
    except ClientError as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error in obtaining storage credentials: {e}",
        ) from e

    return response


# TODO : delete this function since I can use delete_objects instead?
def delete_object(object_url: str):
    key = urlparse(object_url).path[1:]  # to remove initial "/"
    if settings.testing:
        return key
    try:
        s3_client, bucket_name = get_s3_client()
        response = s3_client.delete_object(Bucket=bucket_name, Key=key)
        # TODO: use response
    except ClientError as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error in object deletion: {e}",
        ) from e


def delete_objects(objects_urls: list[str]):
    objects = [{"Key": urlparse(url).path[1:]} for url in objects_urls]
    if settings.testing:
        return objects
    try:
        for sublist in break_into_chunks(objects, settings.boto3_max_delete_objects):
            s3_client, bucket_name = get_s3_client()
            response = s3_client.delete_objects(
                Bucket=bucket_name, Delete={"Objects": sublist}
            )
            # TODO: use response
    except ClientError as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error in objects deletion: {e}",
        ) from e


def break_into_chunks(l: list, chunk_size: int):
    for i in range(0, len(l), chunk_size):
        yield l[i : i + chunk_size]
