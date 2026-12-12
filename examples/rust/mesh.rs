// Deterministic X-then-Y routing and unit-traffic demands, not a timed simulator.
use std::collections::BTreeMap;

type Point = (usize, usize);
type Edge = (Point, Point);

fn xy_route(
    width: usize, height: usize, source: Point, target: Point,
) -> Result<Vec<Point>, &'static str> {
    if width == 0 || height == 0 {
        return Err("mesh dimensions must be positive");
    }
    for (x, y) in [source, target] {
        if x >= width || y >= height {
            return Err("endpoint outside mesh");
        }
    }
    let (mut x, mut y) = source;
    let (tx, ty) = target;
    let mut route = vec![source];
    while x != tx {
        x = if x < tx { x + 1 } else { x - 1 };
        route.push((x, y));
    }
    while y != ty {
        y = if y < ty { y + 1 } else { y - 1 };
        route.push((x, y));
    }
    Ok(route)
}

fn link_load(
    width: usize, height: usize, demands: impl IntoIterator<Item = (Point, Point)>,
) -> Result<BTreeMap<Edge, usize>, &'static str> {
    if width == 0 || height == 0 {
        return Err("mesh dimensions must be positive");
    }
    let mut counts = BTreeMap::<Edge, usize>::new();
    for (source, target) in demands {
        for step in xy_route(width, height, source, target)?.windows(2) {
            let value = counts.entry((step[0], step[1])).or_default();
            *value = value.checked_add(1).ok_or("link count overflow")?;
        }
    }
    Ok(counts)
}

fn main() {
    let size = 4;
    for (label, hotspot) in [("transpose", false), ("corner hotspot", true)] {
        let demands = (0..size).flat_map(|y| {
            (0..size).map(move |x| ((x, y), if hotspot { (size - 1, size - 1) } else { (y, x) }))
        });
        let counts = link_load(size, size, demands).unwrap();
        println!("4x4 {label}: {} active directed links, {} total hops, peak load {}",
            counts.len(), counts.values().sum::<usize>(), counts.values().max().unwrap());
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn manhattan(a: Point, b: Point) -> usize {
        a.0.abs_diff(b.0) + a.1.abs_diff(b.1)
    }

    // Each directed cut crossing requires endpoints on opposite sides.
    // During X movement the source row is fixed; during Y movement the target column is fixed.
    fn cut_crosses((a, b): Edge, s: Point, d: Point) -> bool {
        if a.1 == b.1 {
            s.1 == a.1 && if a.0 < b.0 { s.0 <= a.0 && b.0 <= d.0 }
                         else { d.0 <= b.0 && a.0 <= s.0 }
        } else {
            d.0 == a.0 && if a.1 < b.1 { s.1 <= a.1 && b.1 <= d.1 }
                         else { d.1 <= b.1 && a.1 <= s.1 }
        }
    }

    #[test]
    fn all_small_mesh_paths_and_cut_loads() {
        for width in 1..=4 {
            for height in 1..=4 {
                let nodes: Vec<Point> = (0..height)
                    .flat_map(|y| (0..width).map(move |x| (x, y))).collect();
                let demands: Vec<_> = nodes.iter().copied().flat_map(|s|
                    nodes.iter().copied().map(move |d| (s, d))).collect();
                let edges: Vec<_> = demands.iter().copied()
                    .filter(|&(a,b)| manhattan(a,b) == 1).collect();
                for &(s, d) in &demands {
                    let route = xy_route(width, height, s, d).unwrap();
                    assert_eq!(route.first(), Some(&s));
                    assert_eq!(route.last(), Some(&d));
                    assert_eq!(route.len() - 1, manhattan(s, d));
                    let actual = link_load(width, height, [(s,d)]).unwrap();
                    assert_eq!(actual.values().sum::<usize>(), manhattan(s,d));
                    for &edge in &edges {
                        assert_eq!(actual.get(&edge).copied().unwrap_or(0),
                            usize::from(cut_crosses(edge, s, d)));
                    }
                }
                let actual = link_load(width, height, demands.iter().copied()).unwrap();
                for &(a,b) in &edges {
                    // All ordered source/target pairs; use the closed-form cut cardinality.
                    let expected = if a.1 == b.1 {
                        let k = a.0.min(b.0) + 1;
                        k * (width - k) * height
                    } else {
                        let k = a.1.min(b.1) + 1;
                        k * (height - k) * width
                    };
                    assert_eq!(actual.get(&(a,b)), Some(&expected));
                }
            }
        }
    }

    #[test]
    fn scope_and_weight() {
        assert!(xy_route(0, 2, (0, 0), (0, 0)).is_err());
        assert!(xy_route(2, 2, (0, 0), (2, 0)).is_err());
        assert!(link_load(1, 0, []).is_err());
        let edge = ((0, 0), (1, 0));
        assert_eq!(link_load(2, 1, [edge, edge]).unwrap().get(&edge), Some(&2));
    }
}
