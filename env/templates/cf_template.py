import sys


def set_io(file_name: str = ""):

    # if file_name:
    #     sys.stdin = open(f"{file_name}.in", "r")
    #     sys.stdout = open(f"{file_name}.out", "w")

    pass


sys.setrecursionlimit(2000)
input = sys.stdin.buffer.readline
INF = 10**18


def solve() -> None:
    # n = int(input())
    # a = list(map(int, input().split()))
    # s = input().decode().strip()
    pass


def main() -> None:
    set_io()
    t = 1
    # t = int(input())
    for _ in range(t):
        solve()


if __name__ == "__main__":
    main()
