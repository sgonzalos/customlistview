#Requires AutoHotkey v2.0
#Include migemo.ahk

A_HotkeyInterval := 0

COLOR_HIGHLIGHT := DllCall("GetSysColor", "Int", 13, "UInt") ;0x00D47800 BGR 背景色
COLOR_HIGHLIGHTTEXT := DllCall("GetSysColor", "Int", 14, "UInt") ;0x00FFFFFF ; BGR 文字色

mig := Migemo()

; --- GUI ---
MyGui := Gui("+Resize", "ClipboardHistory v2 Style")
;MyGui.SetFont("s10", "Yu Gothic UI")
MyGui.SetFont("s10", "Roroit BS")
MyGui.OnEvent("Close", Gui_Close)

EditSearch := MyGui.AddEdit("w400")
EditSearch.OnEvent("Change",EditSearch_Change)
LV := MyGui.AddListView("r20 w400 Grid Sort", ["Item"]) ; +0x20 = FullRowSelect

TargetArr := Array()

LV.OnNotify(-12, LV_CustomDraw)
;LV_Update("")

HotIfWinActive("ahk_id" MyGui.Hwnd)
Hotkey("Up",HotKey_Up)
Hotkey("Down",HotKey_Down)
;Hotkey("Enter",HotKey_Enter)
;Hotkey("Escape",HotKey_Escape)
HotIf

;MyGui.Show()

Hotkey("#F1",Gui_Show)
Hotkey("#F2",Explorer)



; --- CustomDraw ---
LV_CustomDraw(GuiCtrl, lParam) {
    global COLOR_HIGHLIGHT, COLOR_HIGHLIGHTTEXT

    static CDDS_PREPAINT        := 0x00000001
    static CDDS_ITEMPREPAINT    := 0x00010001

    static CDRF_NOTIFYITEMDRAW  := 0x20

    ; --- 構造体オフセット（32bit / 64bit 両対応） ---
    ptr := lParam
    hdrSize := A_PtrSize * 3              ; NMHDR
    drawStage := NumGet(ptr, hdrSize, "UInt")

    ; --- PREPAINT：アイテム描画通知を要求 ---
    if (drawStage = CDDS_PREPAINT)
        return CDRF_NOTIFYITEMDRAW

    ; --- ITEMPREPAINT：行単位の描画 ---
    if (drawStage = CDDS_ITEMPREPAINT) {

        ; uItemState のオフセット
        ;uItemState := NumGet(ptr, hdrSize + (A_PtrSize=8 ? 52 : 28), "UInt")
        uItemState := NumGet(lParam, 64, "UInt")

        SelectNo := LV.GetNext(0) - 1
        LVIS_SELECTED := 0x0010
        CurrentNo := NumGet(lParam, 56, "UINT")
        if (SelectNo = CurrentNo) {
            NumPut("UInt", 0, lParam, 64) ;uItemState reset
            NumPut("UInt", COLOR_HIGHLIGHTTEXT, lParam, 80)
            NumPut("UInt", COLOR_HIGHLIGHT, lParam, 84)
            return 0
        }
        return 0
    }
    return 0
}

HotKey_Up(Hotkey){

    Count := LV.GetCount()
    RowNumber := LV.GetNext(0,"Focused")

    if(RowNumber > 1){
        LV.Modify(RowNumber,"-Select -Focus")
        LV.Modify(RowNumber - 1,"Select Focus Vis")
    }else{
        LV.Modify(RowNumber,"-Select -Focus")
        LV.Modify(Count,"Select Focus Vis")	
    }
}
HotKey_Down(Hotkey){

    Count := LV.GetCount()
    RowNumber := LV.GetNext(0,"Focused")

    if(RowNumber < Count){
        LV.Modify(RowNumber,"-Select -Focus")
        LV.Modify(RowNumber + 1,"Select Focus Vis")
    }else{
        LV.Modify(RowNumber,"-Select -Focus")
        LV.Modify(1,"Select Focus Vis")	
    }
}

HotKey_Enter(Hotkey){
    RowNumber := LV.GetNext(0,"Focused")
    SelectText := LV.GetText(RowNumber)
    MsgBox SelectText
}

HotKey_Escape(Hotkey){
    SelectText := ""
    MyGui.Hide()
}

Gui_Close(*){
    ExitApp
}

Gui_Show(Hotkey){
    MyGui.Show()
}

EditSearch_Change(GuiCtrlObj, Info){
    LV_Update(GuiCtrlObj.Text)
}

LV_Update(SearchText){
    
    if(StrLen(SearchText) >= 2){
        pattern := mig.Query(SearchText)
    }else{
        pattern := SearchText
    }

    LV.Delete

    For Item in TargetArr{
        if(pattern = ""){
            LV.Add(, Item)
        }else{
            if(RegExMatch(Item,"i)" . pattern)){
                LV.Add(, Item)
            }
        }		
    }
    LV.Redraw
    LV.Modify(1,"Select Focus Vis")
}

Explorer(Hotkey){
    ;Ret := ExplorerLV(A_Desktop)
    Ret := A_Desktop
    while true {
        if(Ret = ""){
            break
        }else{
            if(DirExist(Ret)){
                Ret := ExplorerLV(Ret)
            }else{
                Run(Ret)
                break
            }
        }
    }
}
ExplorerLV(Dir){

    ;Dir := A_Desktop
    global TargetArr := Array()
    
    loop files Dir . "\*" , 'DF'{
        TargetArr.Push(SymbolAdd(A_LoopFileName,A_LoopFileExt))
        ;TargetArr.Push("󰷏" . A_LoopFileName)
    }
    TargetArr.Push(" " . "..")

    LV_Update("")

    MyGui.Show()

    Ret := LV_WaitEntEsc()
    switch Ret{
        case "Enter": 
            LvText := LV.GetText(Lv.GetNext(0))
            LvText := SymbolDel(LvText)
            if(LvText = ".."){

                FuncRet := RegExReplace(Dir, "\\[^\\]+$","")
            }else{
                FuncRet := Dir . "\" . LvText
            }

        case "Escape":FuncRet := ""
        default: FuncRet := ""
    }

    MyGui.Hide()
    EditSearch.Text := ""
    LV_Update("")

    return FuncRet
}

LV_WaitEntEsc(){
    ih := InputHook("V")
    ih.KeyOpt("{Enter}{Esc}", "E") ; Enter と Esc を有効化
    while true{
        ih.Start()
        ih.Wait()

        if WinActive(MyGui.Hwnd){
            break  
        }
    }
    return ih.EndKey
}

SymbolAdd(FileName,FileExt){
    if(FileExt = ""){
        return " " . FileName
    }
    else{
        return "󰈤 " . FileName
    }
    /*
    switch {
        case InStr(FileExt,"doc","off") : return " " . FileName
        case InStr(FileExt,"xls","off") : return " " . FileName
        case InStr(FileExt,"pdf","off") : return "󰈦 " . FileName
        case InStr(FileExt,"jpg","off") : return "󰈥 " . FileName
        default: return " " . FileName
    }
    */
    return FileName
}

SymbolDel(StrSymbol){
    return RegExReplace(StrSymbol,"^..","")
}