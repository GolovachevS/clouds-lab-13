from flask import Flask

app = Flask(__name__)


@app.get("/")
def index():
    return (
        "<!doctype html><html lang='ru'><head><meta charset='utf-8'>"
        "<title>Практическая работа №13</title></head><body>"
        "<h1>Практическая работа №13</h1>"
        "<p>Sergey Golovachev, группа 231</p>"
        "<p>Flask + Gunicorn + Nginx</p>"
        "<p>Образ подготовлен Packer и Ansible.</p>"
        "</body></html>"
    )
