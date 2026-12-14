// The C++ half of the smoke test: libstdc++ and threads.
#include <atomic>
#include <cstdio>
#include <string>
#include <thread>
#include <vector>

int main()
{
	std::atomic<int> sum{0};
	std::vector<std::thread> threads;
	for (int i = 1; i <= 4; i++)
		threads.emplace_back([&sum, i] { sum += i; });
	for (auto &t : threads)
		t.join();
	std::string line = "libstdc++ threads sum " + std::to_string(sum.load());
	std::printf("%s\n", line.c_str());
	return sum == 10 ? 0 : 1;
}
