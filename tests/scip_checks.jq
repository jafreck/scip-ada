# Coordinates in assertions are one-based source coordinates.
def at($path; $line; $column):
  [.documents[] | select(.relative_path == $path) | .occurrences[]?
   | select(.range[0] == $line - 1 and .range[1] == $column - 1)]
  | if length == 1 then .[0]
    else error("expected one occurrence at \($path):\($line):\($column), got \(length)")
    end;

def links_to($path; $line; $column; $target_path; $target_line; $target_column):
  (at($path; $line; $column)) as $reference
  | (at($target_path; $target_line; $target_column)) as $definition
  | $reference.symbol == $definition.symbol
    and ($definition.symbol_roles % 2 == 1);

def exact_documents($paths):
  ([.documents[]?.relative_path] | sort) == ($paths | sort);

# Local IDs are meaningful only within one document, not across the index.
def index_integrity:
  . as $index
  | ([.documents[]?.symbols[]?, .external_symbols[]?
      | select(.symbol | startswith("local ") | not) | .symbol]) as $globals
  | ([.documents[]?.relative_path] | length == (unique | length))
    and ($globals | length == (unique | length))
    and all(.documents[]?;
      . as $doc
      | (.position_encoding == 3)
        and (.relative_path | startswith("/") | not)
        and (.relative_path | split("/") | all(. != "." and . != ".." and . != ""))
        and ((.occurrences // []) | length > 0)
        and ([.occurrences[]? | [.range, .symbol]] | length == (unique | length))
        and ([.symbols[]?.symbol] | length == (unique | length))
        and all(.occurrences[]?;
          .symbol as $symbol
          | if $symbol | startswith("local ") then
              any($doc.symbols[]?; .symbol == $symbol)
              and any($doc.occurrences[]?;
                .symbol == $symbol and (.symbol_roles % 2 == 1))
            else ($globals | index($symbol)) != null
            end)
        and all(.symbols[]?;
          .symbol as $self
          | (if $self | startswith("local ") then
               any($doc.occurrences[]?;
                   .symbol == $self and (.symbol_roles % 2 == 1))
             else
               any($index.documents[]?.occurrences[]?;
                   .symbol == $self and (.symbol_roles % 2 == 1))
             end)
            and ((.relationships // []) | length == (unique | length))
            and all(.relationships[]?;
              .symbol != $self
              and (.symbol as $target | ($globals | index($target)) != null))))
    and all(.external_symbols[]?; .symbol | startswith("local ") | not);
