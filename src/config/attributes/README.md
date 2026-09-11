# Item attributes (pms 3.33)

This folder holds XML catalogs of valid item attribute keys for `items.lua` / OTB editing.

Only **pms 3.33** is shipped by default:

- `pms333.xml` — `server="pms333"` (`displayName="pms 3.33"`)

ObjectBuilder loads every `*.xml` in this directory. To support another server schema again, drop a new file here following the root shape:

```xml
<?xml version="1.0" encoding="utf-8"?>
<attributes server="myserver" displayName="Display Name" supportsFromToId="true">
  <category name="Category">
    <attribute key="armor" type="number"/>
    <attribute key="name" type="string"/>
  </category>
</attributes>
```

Supported attribute `type` values: `number`, `string`, `boolean`, `mixed`, `data` (nested table).
