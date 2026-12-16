import System.Environment (getArgs)
import Data.List (isInfixOf)
import qualified Data.Map.Strict as M
import qualified Data.Sequence as Seq
import qualified Data.Set as S

type Dists = M.Map (Door, Door) Int
type Grid = [[Char]]

data Door = U | D | L | R deriving (Eq, Ord, Show, Enum, Bounded)

data Room = Room
  { recursive :: Grid
  , mundane   :: Grid
  }

splitSub :: Eq a => [a] -> [a] -> [[a]]
splitSub delim str = go str
  where
    len = length delim
    go [] = [[]]
    go s@(x:xs)
      | take len s == delim = [] : go (drop len s)
      | otherwise = let (h:t) = go xs in (x:h) : t

parse :: String -> M.Map Char Room
parse raw = M.fromList $ map parseBlock blocks
  where
    blocks = filter (not . null) $ splitSub "\n\n\n" (trim raw)
    trim = reverse . dropWhile (== '\n') . reverse . dropWhile (== '\n')
    parseBlock block =
      case splitSub "\n\n" block of
        (header : recursive : mundane : _) ->
          let name = header !! 6
           in (name, Room (lines recursive) (lines mundane))
        _ -> error "Wrong input format"

doorCoord :: Int -> Door -> (Int, Int)
doorCoord n U = (n `div` 2, 0)
doorCoord n D = (n `div` 2, n - 1)
doorCoord n L = (0, n `div` 2)
doorCoord n R = (n - 1, n `div` 2)

mundaneDists :: Grid -> Dists
mundaneDists grid = M.fromList
  [ ((d1, d2), dist)
  | d1 <- [U .. R]
  , let reached = bfs (doorCoord n d1)
  , d2 <- [U .. R]
  , Just dist <- [M.lookup (doorCoord n d2) reached]
  ]
  where
    n = length grid
    isOpen (x, y) =
      x >= 0 && x < n && y >= 0 && y < n && (grid !! y !! x) == '.'

    bfs start = go (Seq.singleton (start, 0)) (M.singleton start 0)
      where
        go Seq.Empty visited = visited
        go ((pos@(x, y), d) Seq.:<| q) visited =
          let neighbors = [ p | p <- [(x, y - 1), (x, y + 1), (x - 1, y), (x + 1, y)]
                              , isOpen p
                              , M.notMember p visited ]
              visited' = foldr (`M.insert` (d + 1)) visited neighbors
              q' = q Seq.>< Seq.fromList [(p, d + 1) | p <- neighbors]
           in go q' visited'

stepRoom :: M.Map Char Dists -> Room -> Dists
stepRoom prevDists (Room grid _) = M.fromList
  [ ((d1, d2), dist)
  | d1 <- [U .. R]
  , let reached = dijkstra (doorCoord n d1, d1)
  , d2 <- [U .. R]
  , Just dist <- [M.lookup (doorCoord n d2, d2) reached]
  ]
  where
    n = length grid
    roomAt (x, y) = (grid !! y) !! x
    neighbors ((x, y), door) = internal ++ external
      where
        cName = roomAt (x, y)
        dMap = M.findWithDefault M.empty cName prevDists
        internal =
          [ (((x, y), door'), w)
          | door' <- [U .. R]
          , door' /= door
          , Just w <- [M.lookup (door, door') dMap]
          ]
        external = case door of
          U | y > 0     -> [(((x, y - 1), D), 1)]
          D | y < n - 1 -> [(((x, y + 1), U), 1)]
          L | x > 0     -> [(((x - 1, y), R), 1)]
          R | x < n - 1 -> [(((x + 1, y), L), 1)]
          _             -> []
          
    dijkstra start = go (S.singleton (0, start)) (M.singleton start 0)
      where
        go pq distMap = case S.minView pq of
          Nothing -> distMap
          Just ((d, u), pq')
            | d > M.findWithDefault maxBound u distMap -> go pq' distMap
            | otherwise ->
                let relax (p, dm) (v, w) =
                      let nd = d + w
                       in if nd < M.findWithDefault maxBound v dm
                            then (S.insert (nd, v) p, M.insert v nd dm)
                            else (p, dm)
                    (pq'', distMap') = foldl relax (pq', distMap) (neighbors u)
                 in go pq'' distMap'

solve :: String -> Int
solve input =
  let rooms = parse input
      level0 = M.map (mundaneDists . mundane) rooms
      levels = iterate (\d -> M.map (stepRoom d) rooms) level0
      finalDists = levels !! 9
   in (finalDists M.! 'T') M.! (L, R)

main :: IO ()
main = do
  args <- getArgs
  input <- case args of
    [filename] -> readFile filename
    _ -> error $ "Input filename"
  putStrLn $ "Solution: " ++ show (solve input)
