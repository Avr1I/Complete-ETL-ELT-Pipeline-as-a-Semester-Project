FROM python:3.12-slim-bookworm
RUN apt-get update && apt-get install -y curl gnupg \
 && curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor -o /usr/share/keyrings/microsoft-prod.gpg \
 && curl -fsSL https://packages.microsoft.com/config/debian/12/prod.list -o /etc/apt/sources.list.d/mssql-release.list \
 && apt-get update && ACCEPT_EULA=Y apt-get install -y msodbcsql18
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app/ /./app/
COPY db_connexion_test.py .
COPY run.py .
ENV PYTHONPATH=/
COPY script.py .
CMD ["python", "run.py","--host=0.0.0.0"]