cmake_minimum_required(VERSION 3.16)
project(my_cpp_app CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_executable(app src/main.cpp)
target_link_libraries(app PRIVATE zmq)
