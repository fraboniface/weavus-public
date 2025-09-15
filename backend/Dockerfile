FROM python:3.11-bookworm

RUN mkdir app
WORKDIR /app

COPY ./requirements.txt /app/requirements.txt
RUN pip install --no-cache-dir --upgrade -r /app/requirements.txt

COPY ./s3_credentials.json /app/s3_credentials.json
COPY ./twilio_trial_credentials.json /app/twilio_trial_credentials.json
COPY ./google_credentials.json /app/google_credentials.json

COPY ./src /app/src
CMD ["uvicorn", "src.main:app", "--proxy-headers", "--host", "0.0.0.0", "--port", "80"]
