import System.Environment (getArgs)
import Data.Set (Set)
import qualified Data.Set as S

type Point = (Int, Int)

parse :: String -> Set Point
parse input =
  S.fromList
    [ (x, y)
    | (y, line) <- zip [0..] (lines input)
    , (x, '#')  <- zip [0..] line
    ]

solveP1 :: Set Point -> Int
solveP1 trees =
  length
    [ ()
    | p1@(x1, y1) <- points
    , p2@(x2, y2) <- points
    , y1 == y2
    , x2 > x1
    , let d = x2 - x1
    , S.member (x1, y1 + d) trees
    , S.member (x2, y2 + d) trees
    ]
  where
    points = S.toList trees

solveP2 :: Set Point -> Int
solveP2 trees =
  (`div` 4) . length $
    [ ()
    | p1@(x1, y1) <- points
    , p2@(x2, y2) <- points
    , p1 /= p2
    , let dx = x2 - x1
          dy = y2 - y1
          p3 = (x2 - dy, y2 + dx)
          p4 = (x1 - dy, y1 + dx)
    , S.member p3 trees
    , S.member p4 trees
    ]
  where
    points = S.toList trees

main :: IO ()
main = do
  args <- getArgs
  case args of
    (filename:_) -> do
      contents <- readFile filename
      let input = parse contents
      putStrLn $ "Part 1: " ++ show (solveP1 input)
      putStrLn $ "Part 2: " ++ show (solveP2 input)
    [] -> putStrLn "Input filename"
