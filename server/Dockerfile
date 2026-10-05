FROM python:3.13-slim

WORKDIR /app
RUN pip install --no-cache-dir "websockets>=15,<16"
COPY server.py .

ENV PORT=8080
EXPOSE 8080
CMD ["python", "server.py"]
