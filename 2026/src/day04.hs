import System.Environment (getArgs)
import Data.List (find, transpose)
import Data.Maybe (fromMaybe)
import qualified Data.ByteString.Char8 as BS

fitsLength :: BS.ByteString -> Int -> Bool
fitsLength barcode l = all validSlot [0 .. l - 1]
  where
    n = BS.length barcode
    validSlot offset = go offset '?'
      where
        go i expected
          | i >= n          = True
          | c == '?'        = go (i + l) expected
          | expected == '?' = go (i + l) c
          | c == expected   = go (i + l) expected
          | otherwise       = False
          where
            c = BS.index barcode i

solve :: BS.ByteString -> Int
solve barcode =
  fromMaybe n $ find (fitsLength barcode) [1 .. n]
  where
    n = BS.length barcode

main :: IO ()
main = do
  args <- getArgs
  case args of
    (filename:_) -> do
      barcodes <- BS.lines <$> BS.readFile filename
      putStrLn $ "Part 1: " ++ show (sum . map solve $ barcodes)
      putStrLn $ "Part 2: " ++ show (solve $ BS.concat barcodes)
    [] -> putStrLn "Input filename"
