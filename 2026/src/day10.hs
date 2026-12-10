import System.Environment (getArgs)
import qualified Data.Map.Strict as M
import qualified Data.Set as S
import qualified Data.Sequence as Seq
import Data.List (foldl')

type Pos = (Int, Int)
type Grid = M.Map Pos Char

parse :: String -> [Grid]
parse input = map toGrid (splitRegions (lines input))
  where
    splitRegions [] = []
    splitRegions ls =
      let (reg, rest) = break null ls
      in reg : splitRegions (dropWhile null rest)
    toGrid rows = M.fromList
      [ ((x, y), ch)
      | (y, row) <- zip [0..] rows
      , (x, ch)  <- zip [0..] row
      ]

neighbors :: Pos -> [Pos]
neighbors (x, y) = [(x, y-1), (x, y+1), (x-1,y), (x+1,y)]

distToShelters :: Grid -> M.Map Pos Int
distToShelters grid = bfs initialQueue initialMap
  where
    shelters = [p | (p, 'S') <- M.toList grid]
    initialMap = M.fromList [(s, 0) | s <- shelters]
    initialQueue = Seq.fromList [(s, 0) | s <- shelters]
    
    bfs Seq.Empty dists = dists
    bfs ((pos, d) Seq.:<| q) dists =
      let nexts = [ n | n <- neighbors pos
                      , M.findWithDefault '#' n grid/= '#'
                      , M.notMember n dists
                      ]
          dists' = foldl' (\acc p -> M.insert p (d+ 1) acc) dists nexts
          q'     = q <> Seq.fromList [(p, d + 1) | p <- nexts]
      in bfs q' dists'

solveP1 :: [Grid] -> Int
solveP1 = product . map regionP1
  where
    regionP1 grid =
      let dists = distToShelters grid
          robots = [p | (p, '@') <- M.toList grid]
      in sum [dists M.! r | r <- robots]

solveP2 :: [Grid] -> Int
solveP2 = product . map regionP2
  where
    regionP2 grid =
      let dists = distToShelters grid
          start = [p | (p, '@') <- M.toList grid]
          h state = maximum [M.findWithDefault maxBound p dists | p <- state]
          step dir (x, y) =
            let next = case dir of
                  'U' -> (x, y - 1)
                  'D' -> (x, y + 1)
                  'L' -> (x - 1, y)
                  'R' -> (x + 1, y)
                  _   -> (x, y)
            in if M.findWithDefault '#' next grid == '#' then (x, y) else next

          astar openSet gScore =
            case S.minView openSet of
              Nothing -> error "No path found"
              Just ((_, g, curr), rest)
                | all (\p -> M.lookup p grid == Just 'S') curr -> g
                | g > M.findWithDefault maxBound curr gScore -> astar rest gScore
                | otherwise ->
                    let nextStates = [map (step d) curr | d <- "UDLR"]
                        (open', g') = foldl' (relax (g + 1)) (rest, gScore) nextStates
                    in astar open' g'

          relax !ng (q, gs) nxt
            | ng < M.findWithDefault maxBound nxt gs =
                let !f = ng + h nxt
                in (S.insert (f, ng, nxt) q, M.insert nxt ng gs)
            | otherwise = (q, gs)
      in astar (S.singleton (h start, 0, start)) (M.singleton start 0)

main :: IO ()
main = do
  args <- getArgs
  input <- case args of
    [filename] -> readFile filename
    _ -> error $ "Input filename"
  let regions = parse input
  putStrLn $ "Part 1: " ++ show (solveP1 regions)
  putStrLn $ "Part 2: " ++ show (solveP2 regions)
