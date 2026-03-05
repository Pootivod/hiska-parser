FROM python:3.12-slim
ARG CYBERPUNK=true
WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

RUN apt-get update && apt-get install -y make wget && rm -rf /var/lib/apt/lists/*

RUN if [ "$CYBERPUNK" = "true" ]; then \
    wget https://raw.githubusercontent.com/git/git/refs/heads/master/contrib/completion/git-prompt.sh; \
    mv git-prompt.sh /root/.git-prompt.sh; \
    echo '. ~/.git-prompt.sh' >> /root/.bashrc; \
    echo 'PROMPT_COMMAND='"'"'PS1_CMD1=$(__git_ps1 " [%s]")'"'"'; PS1='"'"'\[\e[38;5;196;2m\]\H\[\e[0m\] \[\e[38;5;226m\]\u\[\e[0m\] \[\e[38;5;38;1m\]\w\[\e[0;38;5;198m\]${PS1_CMD1}\[\e[38;5;226m\]:\[\e[0m\]'"'"'' >> /root/.bashrc; \
    . /root/.bashrc; \
    fi

COPY app.py .

CMD ["python", "app.py", "data/input.txt"]