import socket
from threading import Thread

# Create a socket object
server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)

# Define the port on which you want to connect
port = 3000

# Bind to the port
server.bind(('192.168.100.72', port))

# Put the socket into listening mode
server.listen(2)
print('Server is on')

clients = []
def handle_client(client):
    while True:
        try:
            msg = client.recv(1024).decode()
            for c in clients:
                if c != client:
                    c.send(msg.encode())
        except:
            clients.remove(client)
            client.close()
            break


while True:
    # Establish a connection with the client
    client, addr = server.accept()
    print('Got connection from', addr)
    clients.append(client)
    Thread(target=handle_client, args=(client,)).start()
