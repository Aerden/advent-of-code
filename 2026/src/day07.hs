import System.Environment (getArgs)
import qualified Data.Map.Strict as M
import Data.Maybe (mapMaybe)
import Data.Ratio (denominator, numerator)

data Location
  = At String Integer Integer
  | Offset String Integer Integer String
  | Between String String String
  deriving (Show)

parseLine :: String -> Maybe Location
parseLine line = case words line of
  [name, "is", "at", coords] ->
    let (x, y) = parsePair coords in Just (At name x y)
  [name, "is", offset, "from", origin] ->
    let (x, y) = parsePair offset in Just (Offset name x y origin)
  [name, "is", "between", x, "and", y] ->
    Just (Between name x y)
  _ -> Nothing
  where
    parsePair s =
      let (a, _ : b) = break (== ',') s
       in (read (removePlus a), read (removePlus b))
    removePlus ('+' : cs) = cs
    removePlus cs = cs

type Equation = (M.Map String Rational, Rational)

toEquations :: Bool -> [Location] -> [Equation]
toEquations isX = map $ \r -> case r of
  At name x y ->
    (M.singleton name 1, fromInteger (if isX then x else y))
  Offset name x y origin ->
    (M.fromListWith (+) [(name, 1), (origin, -1)], fromInteger (if isX then x else y))
  Between name x y ->
    (M.fromListWith (+) [(name, 2), (x, -1), (y, -1)], 0)

solve :: [Equation] -> M.Map String Rational
solve = go []
  where
    go solved [] = foldl' backSub M.empty solved
    go solved ((coeffs, rhs) : rest) =
      let clean = M.filter (/= 0) coeffs
       in case M.minViewWithKey clean of
            Nothing -> go solved rest
            Just ((pivot, c), _) ->
              let normCoeffs = M.map (/ c) clean
                  normRhs = rhs / c
                  eliminate (rCoeffs, rRhs) =
                    case M.lookup pivot rCoeffs of
                      Nothing -> (rCoeffs, rRhs)
                      Just k ->
                        ( M.unionWith (+) rCoeffs (M.map (* (-k)) normCoeffs),
                          rRhs - k * normRhs
                        )
               in go ((pivot, normCoeffs, normRhs) : solved) (map eliminate rest)
    backSub known (pivot, coeffs, rhs) =
      let knownSum =
            sum
              [ c * val
              | (var, c) <- M.toList coeffs
              , var /= pivot
              , Just val <- [M.lookup var known]
              ]
       in M.insert pivot (rhs - knownSum) known

find :: String -> M.Map String Rational -> Integer
find name m =
  case M.lookup name m of
    Just r | denominator r == 1 -> numerator r
    other -> error $ "This shouldn't happen"

main :: IO ()
main = do
  args <- getArgs
  input <- case args of
    [filename] -> readFile filename
    _ -> error "Input filename"
  let locations = mapMaybe parseLine (lines input)
      xs = solve (toEquations True locations)
      ys = solve (toEquations False locations)
  putStrLn $ "Part 1: " ++ show (find "SHOVEL" xs) ++ "," ++ show (find "SHOVEL" ys)
  putStrLn $ "Part 2: " ++ show (find "X" xs) ++ "," ++ show (find "X" ys)
