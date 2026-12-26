{-| @Compiler.ComptimeDependencies — which modules read their imports' text while compiling -}
module Pudu.Compiler.ComptimeDependencies (readsSource) where

import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Declaration (..), Module (..), TypeDeclarationValue (..))

{-| Whether expanding or folding a module can run what it imports, so that a
    dependency's ordinary bodies, and not only its interface, decide the
    result. -}
readsSource :: Module -> Bool
readsSource = any reads' . moduleDeclarations
 where
  reads' (Located _ declaration) = case declaration of
    BindingDeclaration {} -> True
    DeriveDeclaration _ -> True
    DeriveImplDeclaration _ -> True
    TypeDeclaration value -> not (null (typeDerives value))
    _ -> False
