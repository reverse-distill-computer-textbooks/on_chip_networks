"""Deterministic X-then-Y routing and unit-traffic demands, not a timed simulator."""

from collections import Counter
from collections.abc import Iterable

Point = tuple[int, int]
Edge = tuple[Point, Point]


def xy_route(width: int, height: int, source: Point, target: Point) -> list[Point]:
    """Include both endpoints; a self-route has one vertex and no links."""
    if width < 1 or height < 1:
        raise ValueError("mesh dimensions must be positive")
    for x, y in (source, target):
        if not (0 <= x < width and 0 <= y < height):
            raise ValueError("endpoint outside mesh")
    x, y = source
    tx, ty = target
    route = [source]
    while x != tx:
        x += 1 if x < tx else -1
        route.append((x, y))
    while y != ty:
        y += 1 if y < ty else -1
        route.append((x, y))
    return route


def link_load(width: int, height: int, demands: Iterable[tuple[Point, Point]]) -> Counter[Edge]:
    """Count every offered demand once per traversed directed physical link."""
    if width < 1 or height < 1:
        raise ValueError("mesh dimensions must be positive")
    counts: Counter[Edge] = Counter()
    for source, target in demands:
        route = xy_route(width, height, source, target)
        counts.update(zip(route, route[1:]))
    return counts


def demo() -> None:
    size = 4
    nodes = [(x, y) for y in range(size) for x in range(size)]
    for label, sink in (
        ("transpose", lambda x, y: (y, x)),
        ("corner hotspot", lambda x, y: (size - 1, size - 1)),
    ):
        demands = [(source, sink(*source)) for source in nodes]
        counts = link_load(size, size, demands)
        print(f"4x4 {label}: {len(counts)} active directed links, "
              f"{sum(counts.values())} total hops, peak load {max(counts.values())}")


if __name__ == "__main__":
    demo()
