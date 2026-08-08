#include <zmq.hpp>
#include <iostream>
#include <string>
#include <thread>
#include <chrono>
#include <cstdlib>
#include <csignal>
#include <atomic>

static std::atomic<bool> g_running{true};

void handle_signal(int signal) {
    if (signal == SIGTERM || signal == SIGINT) {
        g_running = false;
    }
}

int main() {
    std::signal(SIGTERM, handle_signal);
    std::signal(SIGINT, handle_signal);

    std::string service_name = std::getenv("SERVICE_NAME") ? std::getenv("SERVICE_NAME") : "UNKNOWN";
    std::string app_version = std::getenv("APP_VERSION") ? std::getenv("APP_VERSION") : "0.0.0";

    // Version message on startup (captured by systemd logs)
    std::cout << "[STARTUP] Service " << service_name << " | Version: " << app_version << std::endl;

    zmq::context_t context(1);

    if (service_name == "a") {
        zmq::socket_t publisher(context, zmq::socket_type::pub);
        publisher.bind("tcp://*:5555");
        
        int count = 0;
        while (g_running) {
            std::string msg = "Data from A (" + std::to_string(++count) + ")";
            publisher.send(zmq::buffer(msg), zmq::send_flags::none);
            std::cout << "[LOG A] Sent: " << msg << std::endl;
            std::this_thread::sleep_for(std::chrono::seconds(2));
        }
    } 
    else if (service_name == "b") {
        zmq::socket_t subscriber(context, zmq::socket_type::sub);
        subscriber.connect("tcp://a:5555");
        subscriber.set(zmq::sockopt::subscribe, "");

        zmq::socket_t publisher(context, zmq::socket_type::pub);
        publisher.bind("tcp://*:5556");

        while (g_running) {
            zmq::message_t request;
            auto res = subscriber.recv(request, zmq::recv_flags::dontwait);
            if (res) {
                std::string received(static_cast<char*>(request.data()), request.size());
                std::cout << "[LOG B] Received: " << received << std::endl;
                
                std::string processed = received + " -> Processed by B";
                publisher.send(zmq::buffer(processed), zmq::send_flags::none);
            } else {
                std::this_thread::sleep_for(std::chrono::milliseconds(100));
            }
        }
    }
    else if (service_name == "c" || service_name == "d") {
        zmq::socket_t subscriber(context, zmq::socket_type::sub);
        subscriber.connect("tcp://b:5556");
        subscriber.set(zmq::sockopt::subscribe, "");

        while (g_running) {
            zmq::message_t request;
            auto res = subscriber.recv(request, zmq::recv_flags::dontwait);
            if (res) {
                std::string received(static_cast<char*>(request.data()), request.size());
                std::cout << "[LOG " << service_name << "] Received: " << received << std::endl;
            } else {
                std::this_thread::sleep_for(std::chrono::milliseconds(100));
            }
        }
    }

    std::cout << "[SHUTDOWN] Service " << service_name << " exiting cleanly." << std::endl;
    return 0;
}