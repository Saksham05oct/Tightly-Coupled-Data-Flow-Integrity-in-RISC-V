#include <stdio.h>
#include <stdlib.h>

// Helper function with memory load and store operations
void process_array(int *arr, int size) {
    for (int i = 0; i < size; i++) {
        arr[i] = arr[i] * 2 + 5; // Load from arr[i], compute, store to arr[i]
    }
}

// Function with local memory operations
int calculate_sum(const int *arr, int size) {
    int sum = 0;
    for (int i = 0; i < size; i++) {
        sum += arr[i]; // Load from arr[i]
    }
    return sum;
}

int main() {
    int numbers[5] = {10, 20, 30, 40, 50}; // Stores to stack

    printf("Processing array...\n");
    process_array(numbers, 5);

    int total = calculate_sum(numbers, 5);
    printf("Total sum: %d\n", total);

    return 0;
}
