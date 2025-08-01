ConsoleChat: A Simple Flutter TCP Chat Client
=============================================

This is a simple Flutter application that functions as a chat client, designed to connect to and communicate with a basic TCP server. It's a great example for demonstrating fundamental network communication, state management, and modern Flutter UI principles.

Features
--------

*   **TCP Connection:** Connects to a server using a user-specified IP address and port.

*   **Messaging:** Sends and receives text messages to/from the connected server.

*   **Dynamic Theming:** Toggles between light and dark modes with the press of a button.

*   **Customizable Colors:** Allows the user to pick a primary "seed" color that dynamically changes the app's entire color scheme (Material 3).

*   **Persistent Settings:** Saves user-defined IP, port, theme, and color preferences locally using the `hive_flutter` package.

*   **Pull-to-Refresh:** Reconnects to the server by pulling down on the chat history.

*   **Robust Error Handling:** Displays a `SnackBar` popup window for any connection errors (e.g., server offline, connection lost) instead of crashing.


Prerequisites
-------------

To run this application, you need to have:

*   [Flutter SDK](https://flutter.dev/docs/get-started/install "null") installed.

*   A running TCP server to connect to. The app is designed to work with a basic server that accepts and echoes text messages. Get it from /python/server.py or Releases page (needs Python 3).

Dependencies
------------

*   `flutter_colorpicker`: Used for the color picker dialog.

*   `hive_flutter`: Used for local data persistence of settings.

How to Run
----------

1.  **Clone or create the project:** Place the provided code in a new Flutter project.

2.  **Install dependencies:** Open your terminal in the project directory and run:

        flutter pub get


3.  **Run the application:** Start the app on a connected device or emulator.

        flutter run


4.  **Connect to a server:**

    *   Click the **settings icon** (gear) in the top right corner.

    *   Enter the IP address and port of your TCP server.

    *   Click "Set."

    *   The app will automatically attempt to connect. You can also pull down on the chat history to manually refresh the connection.


Troubleshooting
---------------

### `SocketException: Connection reset by peer`

This is a common error that occurs when the app fails to establish or maintain a connection with the server. If this happens, check the following:

*   **Is the server running?** Make sure your TCP server application is active and listening for connections.

*   **Are the IP and port correct?** Verify that the IP address and port in the app's settings exactly match the server's configuration.

*   **Is a firewall blocking the connection?** Check your device or network firewall settings to ensure they are not blocking traffic to or from the specified port.
