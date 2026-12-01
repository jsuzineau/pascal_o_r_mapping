# CLAUDE.md

## Norme de codage Pascal objet (Free Pascal / Lazarus)

Ces règles s'appliquent à tout code Pascal que tu écris ou modifies dans ce projet.
Quand tu modifies un fichier existant, applique la norme au code que tu écris ou
modifies ; ne reformate pas le reste du fichier sauf si on te le demande.
En cas de doute, suis les exemples ci-dessous à la lettre : les indentations
indiquées sont exactes, au caractère près (espaces, jamais de tabulations).

### 1. Blocs `begin end`

#### 1.1 Règle générale
- Les lignes du corps du bloc et la ligne du `end` ont la même indentation que la ligne du `begin`.

```pascal
begin
xxxxx;
yyyyy;
end;
```

#### 1.2 Bloc principal d'un `program`, d'une `function` ou d'une `procedure`
- Le `end` a la même indentation que le `begin`.
- Les lignes du corps sont indentées de **5 caractères** par rapport au `begin`.

Programme :
```pascal
begin
     xxxxx;
     yyyyy;
end.
```

Fonction ou procédure :
```pascal
begin
     xxxxx;
     yyyyy;
end;
```

### 2. `if then else`
- Le `then` va sur une nouvelle ligne, à la même indentation que le `if`.
- Le `else` va sur une nouvelle ligne, à la même indentation que le `if`.
- L'instruction (ou le `begin` du bloc) du `then` va sur une nouvelle ligne, indentée de **4 caractères** par rapport au `then`.
- L'instruction (ou le `begin` du bloc) du `else` va sur une nouvelle ligne, indentée de **4 caractères** par rapport au `else`.

Instructions simples :
```pascal
if truc > 0
then
    xxxxxx
else
    yyyyyy;
```

Blocs d'instructions :
```pascal
if truc > 0
then
    begin
    xxxxxx;
    yyyyyy;
    end
else
    begin
    zzzzzzz;
    aaaaaaa;
    end;
```

### 3. `while do`
- Le `do` va sur une nouvelle ligne, à la même indentation que le `while`.
- L'instruction (ou le `begin` du bloc) va sur une nouvelle ligne après le `do`, indentée de **2 caractères** par rapport au `do`.

Instruction simple :
```pascal
while truc > 0
do
  xxxxxx;
```

Bloc d'instructions :
```pascal
while truc > 0
do
  begin
  xxxxxx;
  yyyyyy;
  end;
```

### 4. Section `var`
- Saut de ligne après le mot `var`.
- Les déclarations de variables sont indentées de **3 caractères** par rapport au `var`.

```pascal
var
   a: Integer;
   b: String;
```

### 5. Déclaration d'une classe
- Le nom de la classe va sur une nouvelle ligne, indenté de **1 caractère** par rapport au mot `type`.
- Le `=` va sur une nouvelle ligne après le nom de la classe, à la même indentation que le nom.
- Le mot `class` va sur une nouvelle ligne, indenté de **1 caractère** par rapport au `=`.
- Les directives `private`, `public`, `protected`, `published` vont chacune sur une nouvelle ligne, à la même indentation que le mot `class`.
- Les déclarations d'attributs et de méthodes sont indentées de **2 caractères** par rapport au mot `class`.
- Le `end;` a la même indentation que le mot `class`.

```pascal
type
 { TMaClasse }

 TMaClasse
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
    destructor Destroy; override;
  //Host
  public
    Host_id  : cint;
    Host_sock: cint;
  end;
```

### 6. Organisation des membres d'une classe
- Les attributs et méthodes sont regroupés **par aspect**, chaque aspect dans ses propres sections `private`, `public`, `protected`, `published`.
- Chaque aspect est précédé d'un commentaire `//` aligné sur le mot `class`.
- Le constructeur et le destructeur sont regroupés dans une section `public` précédée du commentaire `//Gestion du cycle de vie`, placée **en premier** juste après le mot `class`.

```pascal
type
 { TMaClasse }

 TMaClasse
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
    destructor Destroy; override;
  //Items
  private
    FItems: TBluetoothDevice_array;
    procedure Libere;
  public
    property Items: TBluetoothDevice_array read FItems;
  //code d'erreur
  private
    sError: String;
  //Initialisation
  private
    initialized: Boolean;
    function Initialize: Boolean;
  end;
```

### 7. Déclarations de variables
- Ne jamais déclarer de variables à l'intérieur d'un bloc `begin end` (pas de variables inline).
- Toujours déclarer les variables dans une section `var` qui précède le bloc `begin end;` de la `function` ou de la `procedure`, ou le bloc `begin end.` du programme.

### 8. Nommage
- Les noms des paramètres de `procedure` et de `function` commencent par `_`.
- Les variables déclarées dans une section `var` ne commencent **pas** par `_`.

### 9. Affectations
- Pas d'espace entre l'identificateur et le `:=`.
- Exception : alignement vertical d'un groupe de lignes semblables (voir section 17).

```pascal
Result:= xxx;
```

### 10. Liste de paramètres trop longue pour une ligne
Dans l'en-tête d'une `function` ou d'une `procedure`, si la liste des paramètres ne tient pas sur une ligne :
- un saut de ligne après chaque paramètre ;
- à partir du deuxième, chaque paramètre est aligné sur le début du premier ;
- la parenthèse fermante est alignée sur le début du premier paramètre.

```pascal
procedure Truc( _a: Integer;
                _b: String;
                _c: Double
                );
```

### 11. Taille des blocs
- Le bloc `begin end` du programme principal, d'une `function` ou d'une `procedure` ne doit pas dépasser **15 à 20 lignes**.
- Au besoin, regroupe des lignes en sous-procédures ou sous-fonctions, déclarées juste avant ce bloc et appelées dans ce bloc.
- Une sous-procédure ou sous-fonction imbriquée est indentée de **2 caractères** par rapport à l'en-tête de la procédure qui la contient (voir l'exemple de la section 12).

### 12. `try finally` / `try except`
- Le `finally` (ou le `except`) a la même indentation que le `try`.
- Le corps de chaque partie commence juste après la longueur du mot-clé :
  - corps du `try` indenté de **3 caractères** par rapport au `try` ;
  - corps du `finally` indenté de **7 caractères** par rapport au `finally` ;
  - corps du `except` indenté de **6 caractères** par rapport au `except`.
- Le `end;` qui ferme le `try` a la même indentation que le corps du `finally` (ou du `except`).

```pascal
  procedure Place;
  var
     Texte_Index: Integer;
  begin
       try
          Select_running:= True;
          Texte_Index:= poolTexte.slFiltre.IndexOfObject( blPlay.Texte_bl);
          dsb.Index:= Texte_Index;
       finally
              Select_running:= False;
              end;

       Suivant;
  end;
```

Avec `except` :
```pascal
try
   xxxxxx;
except
      yyyyyy;
      end;
```

### 13. `for do`
- Mêmes règles que le `while do` : le `do` va sur une nouvelle ligne, à la même indentation que le `for` ; l'instruction (ou le `begin`) est indentée de **2 caractères** par rapport au `do`.

```pascal
for I:= 0 to sl.Count-1
do
  begin
  xxxxxx;
  yyyyyy;
  end;
```

### 14. `repeat until`
- Le `until` a la même indentation que le `repeat`.
- Le corps est indenté de **6 caractères** par rapport au `repeat` (il commence juste après le mot `repeat`).

```pascal
repeat
      xxxxxx;
      yyyyyy;
until truc > 0;
```

### 15. `case of`
- Le `of` va sur une nouvelle ligne, à la même indentation que le `case`.
- Chaque étiquette (suivie de `:`) va sur sa propre ligne, indentée de **2 caractères** par rapport au `of`.
- L'instruction (ou le `begin` du bloc) d'une étiquette va sur une nouvelle ligne, indentée de **2 caractères** par rapport à l'étiquette.
- Le `end;` qui ferme le `case` a la même indentation que les étiquettes.

```pascal
case Moment
of
  m_ValeurNoeud:
    Moment:= m_NoeudSuperieur;
  m_NoeudSuperieur:
    if N.Superieur <> nil
    then
        begin
        N:= N.Superieur;
        Moment:= m_NoeudInferieur;
        end
    else
        Moment:= m_RacineNoeud;
  m_RacineNoeud:
    begin
    Courant:= N.Racine;
    N.Free;
    end;
  end;
```

### 16. Parenthèses des appels
- Un espace après la parenthèse ouvrante, aucun avant la parenthèse fermante.

```pascal
ShowMessage( 'Chargement terminé');
Index:= sl.IndexOfObject( blPlay);
```

### 17. Alignement vertical
- Dans un groupe de lignes consécutives semblables, aligne verticalement les éléments correspondants (`.`, `:=`, `:`, `[`, `,`, arguments) en ajoutant des espaces.
- Cet alignement prime sur la règle « pas d'espace avant `:=` ».

```pascal
fPlay.mCyrillique      .Font.Size:= 20;
fPlay.mFrancais        .Font.Size:= 20;
fPlay.mTranslitteration.Font.Size:= 20;

blTexte.Cyrillique      := slCyrillique      [I];
blTexte.Translitteration:= slTranslitteration[I];
blTexte.Francais        := slFrancais        [I];
```

### Exemples complets

```pascal
function TMaClasse.Compte( _Seuil: Integer): Integer;
var
   i: Integer;
begin
     Result:= 0;
     i:= 0;
     while i < Length( FItems)
     do
       begin
       if FItems[i].Valeur > _Seuil
       then
           Result:= Result + 1;
       i:= i + 1;
       end;
end;
```

```pascal
procedure TfChargement.bChargerClick(Sender: TObject);
var
   I: Integer;
   blTexte: TblTexte;
begin
     poolTexte.Vider_table;

     slCyrillique      .LoadFromFile( RepertoireTexte+'01_cyrillique.txt'      , TEncoding.UTF8);
     slTranslitteration.LoadFromFile( RepertoireTexte+'02_translitteration.txt', TEncoding.UTF8);
     slFrancais        .LoadFromFile( RepertoireTexte+'03_français.txt'        , TEncoding.UTF8);
     for I:= 0 to slCyrillique.Count-1
     do
       begin
       blTexte:= poolTexte.Assure( I+1);
       blTexte.Cyrillique      := slCyrillique      [I];
       blTexte.Translitteration:= slTranslitteration[I];
       blTexte.Francais        := slFrancais        [I];
       blTexte.Save_to_database;
       end;
     ShowMessage( 'Chargement terminé');
end;
```

## Conventions des applications

### Fichier de configuration (INI)
- La configuration d'une application est dans `etc/_Configuration.ini`, sous-répertoire `etc` du dossier de l'exécutable.
- On y accède uniquement par l'instance `EXE_INI` de l'unité `uEXE_INI` (`pascal_o_r_mapping/02_Units/uEXE_INI.pas`) :
  ne pas créer de `TIniFile`, ne pas utiliser `GetAppConfigFile`.
- La section `Options` sert aux réglages généraux (constante `inis_Options`) ; une fiche peut avoir sa propre section.

```pascal
eSource.Text:= EXE_INI.ReadString( inis_Options, 'Source', '');
EXE_INI.WriteString( inis_Options, 'Source', eSource.Text);

cbSchemas.Checked:= EXE_INI.ReadBool( inis_Options, 'cbSchemas', cbSchemas.Checked);
EXE_INI.WriteBool( inis_Options, 'cbSchemas', cbSchemas.Checked);
```
