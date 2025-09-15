import json
import requests

from twilio.rest import Client as TwilioClient
from twilio.base.exceptions import TwilioRestException

from .config import settings


class OctopushClient:
    def __init__(self):
        with open(settings.octopush, "r", encoding="utf-8") as f:
            creds = json.load(f)

        self.headers = {
            "Content-Type": "application/json",
            "api-key": creds["api-key"],
            "api-login": creds["api-login"],
        }
        self.send_url = creds["otp-send-url"]
        self.validate_url = creds["otp-validate-url"]

    def send(self, number: str) -> bool:
        data = {"phone_number": number}
        response = requests.post(
            self.send_url,
            headers=self.headers,
            data=json.dumps(data),
        )
        d = response.json()
        if d["code"] == 0 and d.get("otp_request_token"):
            return True
        return False

    def validate(self, number: str, otp: str) -> bool:
        data = {"code": otp, "phone_number": number}
        response = requests.put(
            self.validate_url,
            headers=self.headers,
            data=json.dumps(data),
        )
        d = response.json()
        if d["code"] == 0:
            return True
        return False


class MyTwilioClient:
    def __init__(self):
        with open(settings.twilio, "r", encoding="utf-8") as f:
            creds = json.load(f)

        self._client = TwilioClient(creds["account_sid"], creds["auth_token"])
        self.creds = creds

    def send(self, number: str) -> bool:
        try:
            self._client.verify.v2.services(
                self.creds["verify_service_id"]
            ).verifications.create(to=number, channel="sms")
            return True
        except TwilioRestException:
            return False

    def validate(self, number: str, otp: str) -> bool:
        verification_check = self._client.verify.v2.services(
            self.creds["verify_service_id"]
        ).verification_checks.create(to=number, code=otp)
        otp_valid = verification_check.status == "approved"
        return otp_valid
