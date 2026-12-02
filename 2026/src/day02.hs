import System.Environment (getArgs)
import Data.List (foldl', sortOn)
import Data.Maybe (mapMaybe)
import Data.Ord (Down (..))

convert :: Char -> Maybe Int
convert 'r' = Just 0
convert 'o' = Just 1
convert 'y' = Just 2
convert 'g' = Just 3
convert 'b' = Just 4
convert 'v' = Just 5
convert _ = Nothing

stepDist :: Int -> Int -> Int
stepDist curr next =
  let d = (next - curr) `mod` 6
  in if d == 0 then 6 else d

solveP1 :: [Int] -> Int
solveP1 = fst . foldl' move (0, 0)
  where
    move (total, curr) next = (total + stepDist curr next, next)

solveP2 :: [Int] -> Int
solveP2 = solveP1 . sortOn (Down . priority)
  where
    priority 0 = 6
    priority n = n

main :: IO ()
main = do
  args <- getArgs
  case args of
    (filename:_) -> do
      contents <- readFile filename
      let input = mapMaybe convert contents
      putStrLn $ "Part 1: " ++ show (solveP1 input)
      putStrLn $ "Part 2: " ++ show (solveP2 input)
    [] -> putStrLn "Input filename"
