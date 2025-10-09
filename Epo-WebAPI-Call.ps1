#########################.\Epo-WebAPI-Call.ps1 -url "https://10.50.60.37:8443" -user "admin" -pass "P@ssw0rd" -tagname "migrasi" -filepath ".\endpointlist\sample_data.txt"
param([string] $url,
[string] $user,
[string] $pass,
[string] $tagname,
[string] $filepath)


Write-Host ''
Write-Host '#########################'
Write-Host '#' (Get-Date) '#'
Write-Host '#########################'
Write-Host ''


#$person = New-Object -TypeName PSCustomObject
$EndpointStatus =  @()

#$BASE_URL="https://eposerver:8443/remote/core.help"
#GLOBAL VARIABLE
$code= @"
        using System.Net;
        using System.Security.Cryptography.X509Certificates;
        public class TrustAllCertsPolicy : ICertificatePolicy {
            public bool CheckValidationResult(ServicePoint srvPoint, X509Certificate certificate, WebRequest request, int certificateProblem) {
                return true;
            }
        }
"@
Add-Type -TypeDefinition $code -Language CSharp
[System.Net.ServicePointManager]::CertificatePolicy = New-Object TrustAllCertsPolicy


$BASE_URL= $url+"/remote/"
$URL_FORMAT=":output=json"
$tagid=0

$pwd = ConvertTo-SecureString $pass -AsPlainText -Force
$cred = New-Object Management.Automation.PsCredential ($user,$pwd)







############
# FUNCTION #
############

function Get-json-format{param([string] $string_input)
$string_input=$string_input -replace 'OK:',""
return $string_input
}

function Get-Tags{
#Write-Host $tagname
$URL=$BASE_URL+"system.findTag?:output=json&searchText="+$tagname
Write-host $URL
$r=Invoke-RestMethod -Uri $URL -Credential $cred
#$r
$rjson=Get-json-format($r)

$rjson=$rjson|ConvertFrom-Json
#$rjson.count 


if ($rjson.count -gt 1){
Write-host "We found that there are " $rjson.count "Tag Name, Please chose one of them : "

for ($n=0; $n -lt $rjson.count; $n++){
$num=($n + 1)

Write-host $num'.' $rjson[$n].tagName
}
write-host ""
write-Host "We found there are multi tagname contains $tagname, "
$input =Read-Host "Please chose the tag name by enter the number "
$input=$input - 1

#$request_Tag=
#$rjson[($input -= 1)].tagId
#$rjson[($input -= 1)].tagName
$request_Tag="{tagid:'"+$rjson[$input].tagId+"',tagname:'"+$rjson[$input].tagName+"'}"



}elseif ($rjson.count -eq 1){


$request_Tag="{tagid:'"+$rjson[0].tagId+"',tagname:'"+$rjson[0].tagName+"'}"



}else{
write-host "TagID No Found"
write-host "Exit"
exit

}
return $request_Tag
}




####################FUNCTION CHECK-SYSTEMNAME
function Check-SystemName{param([string]$systemname,[bool]$IsLogged = $true)


$URL=$BASE_URL+"system.find?:output=json&searchText="+$systemname
$r=Invoke-RestMethod -Uri $URL -Credential $cred
$rjson=Get-json-format($r)
$robject=$rjson|ConvertFrom-Json



if ($robject.count -eq 1){
if ($IsLogged -eq $true){Write-host "Hostname [$systemname] Is Found"}

}else{

if ($IsLogged -eq $true){write-host "Could Not Found [$systemname] In The System Tree"}

}
return $rjson
}



################FUNCTION
function Apply-Tagging {param([string] $systemname)

$URL=$BASE_URL+"system.applyTag?:output=json"
$BODY_PARAM="names=$systemname&tagID=$tag_id"

#Write-Host $BODY_PARAM
$r=Invoke-RestMethod -Uri $URL -Credential $cred -Method Post -Body $BODY_PARAM
$robject=Get-json-format($r)
$robject=$robject -replace "`r`n", ""
$robject=$robject -replace "  ", ""

#$robject
#$robject=$rjson|ConvertFrom-Json

if ($robject -eq 1){
    Write-host "Successed Apply Tagging to [$systemname]"

}else{
    Write-host "Failed Apply Tagging to [$systemname]"
}

$sysdetail=Check-SystemName -systemname $systemname -IsLogged $false
$sysdetail=$sysdetail|ConvertFrom-Json
$request_Tag="{SystemName:'"+$sysdetail[0]."EPOComputerProperties.ComputerName"+"',SystemTags:'"+$sysdetail[0]."EPOLeafNode.Tags"+"',SystemGroup:'"+$sysdetail[0]."EPOBranchNode.AutoID"+"',ApplyTagStatus:'"+$robject+"'}"
$request_Tag=$request_Tag|ConvertFrom-json
return $request_Tag
}



###########
#FIND TAGS#
###########
Write-Host "Checking Tag Name $tagname"
$tag=Get-Tags
$tg=$tag|Convertfrom-json
$tag_id=$tg.tagid
$tag_name=$tg.tagname
Write-Host "Tag Name [$tag_name] is using TagID [$tag_id]"   

##########
#FIND EPO#
##########
$endpointlist=Get-Content -Path $filepath
foreach ($hostname in $endpointlist){
Write-Host ""
$result=Check-SystemName($hostname)
$result=$result|ConvertFrom-Json
if ($result.count -eq 1){
    Write-host "Applying Tag Name [$tag_name] to system [$hostname]"
    $rs=Apply-Tagging($hostname)
    $EndpointStatus += New-Object -TypeName psobject -Property @{SystemName=$hostname; SystemTreeStatus=$result.count; ApplyTagStatus=$rs.ApplyTagStatus; Tags=$rs.SystemTags; GroupID=$rs.SystemGroup}
}else{
    $EndpointStatus += New-Object -TypeName psobject -Property @{SystemName=$hostname; SystemTreeStatus=$result.count; ApplyTagStatus=0; Tags='-'; GroupID='0'}
}

#$hostname+"|"+$result.count
#Adding data into object
#$rs=$rs|ConvertFrom-json

}



write-host ""

#$EndpointStatus

$TotalNotfound=@($EndpointStatus | Select-Object *|Where-Object {$_.SystemTreeStatus -eq 0}).count
$Totalfound=@($EndpointStatus | Select-Object *|Where-Object {$_.SystemTreeStatus -eq 1}).count
$TotalSucceedApllyTag=@($EndpointStatus | Select-Object *|Where-Object {$_.ApplyTagStatus -eq 1}).count
$TotalFailedApllyTag=@($EndpointStatus | Select-Object *|Where-Object {$_.ApplyTagStatus -eq 0}).count

write-host ""
write-host "+++++++++++++++++++++++++++++++++++++++++"
write-host "Endpoint Found = $Totalfound"
write-host "Endpoint Not Found = $TotalNotfound"
write-host "Endpoint Succeed Apply Tag = $TotalSucceedApllyTag"
write-host "Endpoint Failed Apply Tag = $TotalFailedApllyTag"
write-host "+++++++++++++++++++++++++++++++++++++++++"
write-host ""
write-host ""

$EndpointStatus|Select-Object SystemName,SystemTreeStatus,ApplyTagStatus,Tags,GroupID |convertto-csv
$EndpointStatus|Select-Object SystemName,SystemTreeStatus,ApplyTagStatus,Tags,GroupID|convertto-csv|out-file .\endpointcsv.log

