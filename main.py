from ollama import chat

resp = chat(
    model="llama3.2",
    messages=[{"role": "user", "content": "Скажи 3 пункта, что такое VLAN."}],
)
print(resp.message.content)
print("wtf")