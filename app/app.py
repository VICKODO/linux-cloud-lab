from flask import Flask
import socket, datetime

app = Flask(__name__)

@app.route("/")
def home():
    return f"""
    <h1>Victor's Linux Cloud Lab</h1>
    <p>Flask app running behind nginx on AWS EC2</p>
    <p>Server: {socket.gethostname()}</p>
    <p>Time: {datetime.datetime.now():%Y-%m-%d %H:%M:%S}</p>
    """

@app.route("/health")
def health():
    return {"status": "ok"}
