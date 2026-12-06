{-# OPTIONS_GHC -Wno-x-partial #-}
import System.Environment (getArgs)
import System.Exit (die)
import qualified Data.IntMap.Strict as IM
import qualified Data.IntSet as IS
import qualified Data.Set as S
import qualified Data.Map.Strict as M
import Data.List (foldl', maximumBy)
import Data.Ord (comparing)

type Graph = IM.IntMap IS.IntSet

parseGraph :: String -> Graph
parseGraph = foldl' addLine IM.empty . lines
  where
    addLine g line =
      let (uStr, rest) = break (== '-') line
          u = read uStr
          vs = map read . splitCommas $ drop 1 rest
        in foldl' (\acc v -> addEdge u v acc) g vs
    addEdge u v =
      IM.insertWith IS.union u (IS.singleton v) . IM.insertWith IS.union v (IS.singleton u)
    splitCommas "" = []
    splitCommas s =
      let (w, rest) = break (== ',') s
       in w : case rest of
            [] -> []
            (_ : xs) -> splitCommas xs

parseCoords :: String -> ((Int, Int), (Int, Int), (Int, Int))
parseCoords input =
  case map parseCoord (filter (not . null) (lines input)) of
    [p1, p2, p3] -> (p1, p2, p3)
    _ -> error "Wrong format"
  where
    parseCoord line =
      let (xStr, rest) = break (== ',') line
       in (read xStr, read (drop 1 rest))

embedGrid :: Graph -> IM.IntMap (Int, Int)
embedGrid g =
  case dfs (IM.singleton 1 (0, 0)) (M.singleton (0, 0) 1) of
    (sol : _) -> sol
    [] -> error "This shouldn't happen"
  where
    dfs coords used
      | IM.size coords == IM.size g = [coords]
      | otherwise =
          let frontier =
                [ (v, placedNeighbors)
                | u <- IM.keys coords,
                  v <- IS.toList (g IM.! u),
                  v `IM.notMember` coords,
                  let placedNeighbors = [coords IM.! w | w <- IS.toList (g IM.! v), w `IM.member` coords]
                ]
              (v, placedNeighbors) = maximumBy (comparing (length . snd)) frontier
              (ux, uy) = head placedNeighbors
              candidates =
                [ cand
                | cand@(cx, cy) <- [(ux + 1, uy), (ux - 1, uy), (ux, uy + 1), (ux, uy - 1)],
                  cand `M.notMember` used,
                  all (\(wx, wy) -> abs (cx - wx) + abs (cy - wy) == 1) placedNeighbors,
                  all
                    ( \adj ->
                        case M.lookup adj used of
                          Just w -> IS.member w (g IM.! v)
                          Nothing -> True
                    )
                    [(cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)]
                ]
           in concatMap
                (\cand -> dfs (IM.insert v cand coords) (M.insert cand v used))
                candidates

symmetries :: (Int, Int) -> [(Int, Int)]
symmetries (x, y) =
  [ (x, y), (-y, x), (-x, -y), (y, -x),
    (-x, y), (y, x), (x, -y), (-y, -x)
  ]

solveP1 :: Graph -> Int
solveP1 g = go boundary boundary
  where
    boundary = IS.fromList [u | (u, ns) <- IM.toList g, IS.size ns <= 3]
    go visited frontier
      | IS.size visited == IM.size g = head (IS.toList frontier)
      | otherwise =
          let nextFrontier =
                IS.filter (`IS.notMember` visited) $
                  IS.unions [g IM.! u | u <- IS.toList frontier]
           in go (IS.union visited nextFrontier) nextFrontier

solveP2 :: Graph -> (Int, Int) -> (Int, Int) -> (Int, Int) -> (Int, Int)
solveP2 g p1 p2 p3 = head matches
  where
    local = embedGrid g
    (l1, l2, l3, lTarget) = (local IM.! 1, local IM.! 2, local IM.! 3, local IM.! 2026)

    matches =
      [ (tx + dx, ty + dy)
      | (s1@(sx1, sy1), s2, s3, (tx, ty)) <-
          zip4 (symmetries l1) (symmetries l2) (symmetries l3) (symmetries lTarget),
        let dx = fst p1 - sx1,
        let dy = snd p1 - sy1,
        (fst s2 + dx, snd s2 + dy) == p2,
        (fst s3 + dx, snd s3 + dy) == p3
      ]

    zip4 (a : as) (b : bs) (c : cs) (d : ds) = (a, b, c, d) : zip4 as bs cs ds
    zip4 _ _ _ _ = []

main :: IO ()
main = do
  args <- getArgs
  (inputFile, coordsFile) <- case args of
    [inF, coordF] -> pure (inF, coordF)
    _ -> die "Input filename"

  input <- readFile inputFile
  coordsInput <- readFile coordsFile

  let graph = parseGraph input
      (p1, p2, p3) = parseCoords coordsInput

  putStrLn $ "Part 1: " ++ show (solveP1 graph)
  let (x, y) = solveP2 graph p1 p2 p3
  putStrLn $ "Part 2: " ++ show x ++ "," ++ show y
