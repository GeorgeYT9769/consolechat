import socket
from threading import Thread

# Create a socket object
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)

# Define the port on which you want to connect
port = 3000

# Connect to the server on local computer
s.connect(('192.168.100.72', port))

def receive():
    while True:
        print(s.recv(1024).decode())

Thread(target=receive).start()

while True:
    s.send(input('').encode())
