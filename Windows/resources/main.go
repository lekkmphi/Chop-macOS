package main

import (
	"image/png"
	"os"

	"github.com/tc-hib/winres"
	"github.com/tc-hib/winres/version"
)

func check(err error) {
	if err != nil {
		panic(err)
	}
}
func main() {
	if len(os.Args) != 3 {
		panic("usage: go run ./resources VERSION BUILD")
	}
	f, err := os.Open("ui/icon.png")
	check(err)
	defer f.Close()
	img, err := png.Decode(f)
	check(err)
	ic, err := winres.NewIconFromResizedImage(img, []int{256, 128, 64, 48, 32, 24, 16})
	check(err)
	ico, err := os.Create("res/chop.ico")
	check(err)
	check(ic.SaveICO(ico))
	check(ico.Close())
	var r winres.ResourceSet
	check(r.SetIcon(winres.ID(1), ic))
	var info version.Info
	check(info.Set(version.LangDefault, version.ProductName, "Chớp"))
	check(info.Set(version.LangDefault, version.FileDescription, "Chớp — Screen capture and annotation"))
	check(info.Set(version.LangDefault, version.OriginalFilename, "Chop.exe"))
	info.SetFileVersion(os.Args[1] + "." + os.Args[2])
	info.SetProductVersion(os.Args[1])
	r.SetVersionInfo(info)
	r.SetManifest(winres.AppManifest{Description: "Chớp", DPIAwareness: winres.DPIPerMonitorV2, Compatibility: winres.Win10AndAbove, UseCommonControlsV6: true})
	o, err := os.Create("chop_windows_amd64.syso")
	check(err)
	check(r.WriteObject(o, winres.ArchAMD64))
	check(o.Close())
}
