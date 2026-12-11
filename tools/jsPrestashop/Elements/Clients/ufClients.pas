unit ufClients;
{                                                                               |
    Author: Jean SUZINEAU <Jean.Suzineau@wanadoo.fr>                            |
            http://www.mars42.com                                               |
                                                                                |
    Copyright 2026 Jean SUZINEAU - MARS42                                       |
                                                                                |
    This program is free software: you can redistribute it and/or modify        |
    it under the terms of the GNU Lesser General Public License as published by |
    the Free Software Foundation, either version 3 of the License, or           |
    (at your option) any later version.                                         |
                                                                                |
    This program is distributed in the hope that it will be useful,             |
    but WITHOUT ANY WARRANTY; without even the implied warranty of              |
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the               |
    GNU Lesser General Public License for more details.                         |
                                                                                |
    You should have received a copy of the GNU Lesser General Public License    |
    along with this program.  If not, see <http://www.gnu.org/licenses/>.       |
                                                                                |
|                                                                               }
{
Fiche de préparation de l'audience Mailjet:
glisser-déposer du CSV des clients exporté de Prestashop,
contrôle manuel par case à cocher, écriture de Mailjet.csv
dans le répertoire du fichier déposé (voir uClients_Mailjet).
}

{$mode objfpc}{$H+}

interface

uses
    uClients_Mailjet,
    Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
    Grids;

type

 { TfClients }

 TfClients
 =
  class(TForm)
    bEcrire: TButton;
    lConsigne: TLabel;
    lFichier: TLabel;
    lStatut: TLabel;
    pBas: TPanel;
    pHaut: TPanel;
    sg: TStringGrid;
    procedure bClientsClick(Sender: TObject);
    procedure bEcrireClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure sgCheckboxToggled(Sender: TObject; aCol, aRow: Integer;
     aState: TCheckboxState);
    procedure sgPrepareCanvas(Sender: TObject; aCol, aRow: Integer;
     aState: TGridDrawState);
  //Clients
  private
    Clients: TClients;
    procedure Charge( _NomFichier: String);
  //Lignes à contrôler (les clients avec ventes sont retenus sans contrôle)
  private
    Lignes: TClient_array;
    procedure Construit_Lignes;
    function Client_de_ligne( _Row: Integer): TClient;
  //Affichage
  private
    procedure Affiche;
    procedure Affiche_Statut;
  end;

var
 fClients: TfClients;

implementation

{$R *.lfm}

const
     col_Retenu     = 0;
     col_Categorie  = 1;
     col_Score      = 2;
     col_Raisons    = 3;
     col_Email      = 4;
     col_Prenom     = 5;
     col_Nom        = 6;
     col_Ventes     = 7;
     col_Inscription= 8;

     Coches: array[Boolean] of String= ( '0', '1');

     Couleur_suspect= TColor( $00C8C8FF); //rouge pâle

{ TfClients }

procedure TfClients.FormCreate(Sender: TObject);
begin
     Clients:= TClients.Create;
end;

procedure TfClients.FormDestroy(Sender: TObject);
begin
     FreeAndNil( Clients);
end;

procedure TfClients.Construit_Lignes;
var
   c: TClient;
begin
     SetLength( Lignes, 0);
     for c in Clients.Items
     do
       if c.Categorie <> cc_Ventes
       then
           begin
           SetLength( Lignes, Length( Lignes)+1);
           Lignes[High( Lignes)]:= c;
           end;
end;

function TfClients.Client_de_ligne( _Row: Integer): TClient;
begin
     if (_Row >= 1) and (_Row <= Length( Lignes))
     then
         Result:= Lignes[_Row-1]
     else
         Result:= nil;
end;

procedure TfClients.FormDropFiles(Sender: TObject; const FileNames: array of string);
begin
     if Length( FileNames) > 0
     then
         Charge( FileNames[0]);
end;

procedure TfClients.Charge( _NomFichier: String);
begin
     try
        Clients.Charge( _NomFichier);
        lFichier.Caption:= _NomFichier+'   →   fichiers écrits dans '+Clients.Repertoire;
     except
           on E: Exception
           do
             begin
             lFichier.Caption:= 'Erreur de chargement de '+_NomFichier;
             MessageDlg( E.Message, mtError, [mbOK], 0);
             end;
           end;
     Affiche;
end;

procedure TfClients.Affiche;
var
   I: Integer;
  procedure Affiche_ligne( _Row: Integer; _c: TClient);
  begin
       sg.Cells[col_Retenu     , _Row]:= Coches[_c.Retenu];
       sg.Cells[col_Categorie  , _Row]:= _c.Categorie_Libelle;
       sg.Cells[col_Score      , _Row]:= IntToStr( _c.Score);
       sg.Cells[col_Raisons    , _Row]:= _c.Raisons;
       sg.Cells[col_Email      , _Row]:= _c.Email;
       sg.Cells[col_Prenom     , _Row]:= _c.Prenom;
       sg.Cells[col_Nom        , _Row]:= _c.Nom;
       sg.Cells[col_Ventes     , _Row]:= _c.Ventes;
       sg.Cells[col_Inscription, _Row]:= _c.Inscription;
  end;
begin
     Construit_Lignes;
     sg.RowCount:= 1 + Length( Lignes);
     for I:= 0 to High( Lignes)
     do
       Affiche_ligne( I+1, Lignes[I]);
     bEcrire.Enabled:= Clients.Count > 0;
     Affiche_Statut;
end;

procedure TfClients.Affiche_Statut;
begin
     lStatut.Caption
     :=
       Format( '%d clients : %d avec ventes (retenus d''office, non affichés), '
              +'%d titre sans ventes, %d sans titre.   '
              +'%d retenus pour Mailjet.',
               [
               Clients.Count,
               Clients.Count_Categorie( cc_Ventes           ),
               Clients.Count_Categorie( cc_Titre_sans_ventes),
               Clients.Count_Categorie( cc_Sans_titre       ),
               Clients.Count_Retenus
               ]);
end;

procedure TfClients.sgCheckboxToggled(Sender: TObject; aCol, aRow: Integer;
 aState: TCheckboxState);
var
   c: TClient;
begin
     c:= Client_de_ligne( aRow);
     if c <> nil
     then
         begin
         c.Retenu:= aState = cbChecked;
         sg.InvalidateRow( aRow);
         Affiche_Statut;
         end;
end;

procedure TfClients.sgPrepareCanvas(Sender: TObject; aCol, aRow: Integer;
 aState: TGridDrawState);
var
   c: TClient;
begin
     c:= Client_de_ligne( aRow);
     if c = nil
     then
         //ligne de titre
     else
         begin
         if c.Suspect and not (gdSelected in aState)
         then
             sg.Canvas.Brush.Color:= Couleur_suspect;
         if not c.Retenu
         then
             sg.Canvas.Font.Color:= clGrayText;
         end;
end;

procedure TfClients.bEcrireClick(Sender: TObject);
var
   NomFichier: String;
   Confirme: Boolean;
begin
     NomFichier:= Clients.Repertoire+NomFichier_Mailjet;
     Confirme:= not FileExists( NomFichier);
     if not Confirme
     then
         Confirme:= mrYes = MessageDlg( NomFichier+' existe déjà.'#13#10'Remplacer les fichiers ?',
                                        mtConfirmation, [mbYes, mbNo], 0);
     if Confirme
     then
         begin
         Clients.Ecrit;
         ShowMessage(  'Fichiers écrits dans '+Clients.Repertoire+' :'#13#10
                      +'  '+NomFichier_Mailjet                 +' ('+IntToStr( Clients.Count_Retenus)+' contacts)'#13#10
                      +'  '+NomFichier_Mailjet_ecartes         +#13#10
                      +'  '+NomFichier_clients_ventes          +#13#10
                      +'  '+NomFichier_clients_titre_not_ventes);
         end;
end;

procedure TfClients.bClientsClick(Sender: TObject);
begin

end;

end.

