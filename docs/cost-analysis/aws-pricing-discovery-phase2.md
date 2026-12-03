# AWS Pricing Discovery – Cloud Native Event Platform (Phase 2)

**Purpose:** Reusable notes and commands used to inspect AWS On-Demand pricing for the Phase 2 lab architecture before provisioning resources.

**Pricing snapshot last updated:** 2026-12-01 (AWS Pricing API discovery; verify rates again before deployment).

| Setting | Value |
|---|---|
| AWS workload region | `us-east-2` (US East – Ohio) |
| AWS Pricing API endpoint region | `us-east-1` |
| Pricing location filter | `US East (Ohio)` |
| Pricing method | AWS Price List API (`aws pricing get-products`) |
| Lab budget alert | USD 5 (already configured by the account owner) |
| Deployment status | Not deployed; pricing discovery only |

> **Important:** The Pricing API endpoint is called in `us-east-1`, but the `location` filter selects prices for `us-east-2` (Ohio). These are two different region settings and should not be confused.

---

## 1. Prerequisites

- AWS CLI v2 configured and authenticated.
- Permission to call AWS Pricing API actions, including `pricing:DescribeServices` and `pricing:GetProducts`.
- Python 3 available for parsing the returned JSON.
- `jq` is not required by the scripts below.

Check the active identity and CLI region:

```bash
aws sts get-caller-identity
aws configure get region
aws pricing describe-services \
  --region us-east-1 \
  --service-code AmazonEC2 \
  --query 'Services[0].ServiceCode' \
  --output text
```

The Pricing API is queried through `--region us-east-1`. The expected service response is `AmazonEC2`.

---

## 2. EC2 On-Demand price – `t3.medium` Linux

This query filters for:
- Instance type: `t3.medium`
- Region/location: US East (Ohio)
- Operating system: Linux
- Shared tenancy
- On-Demand/used capacity

```bash
aws pricing get-products \
  --region us-east-1 \
  --service-code AmazonEC2 \
  --filters \
    Type=TERM_MATCH,Field=instanceType,Value=t3.medium \
    Type=TERM_MATCH,Field=location,Value="US East (Ohio)" \
    Type=TERM_MATCH,Field=operatingSystem,Value=Linux \
    Type=TERM_MATCH,Field=tenancy,Value=Shared \
    Type=TERM_MATCH,Field=preInstalledSw,Value=NA \
    Type=TERM_MATCH,Field=capacitystatus,Value=Used \
  --max-results 5 \
  --output json
```

**Observed result:** `$0.0416 per On Demand Linux t3.medium Instance Hour`.

For two worker nodes running for four hours:

`2 × 4 × $0.0416 = $0.3328`

---

## 3. RDS PostgreSQL instance price – `db.t4g.micro`

### 3.1 Check that the instance/version/storage combination is orderable

This is an availability/orderability check, not a price query:

```bash
aws rds describe-orderable-db-instance-options \
  --region us-east-2 \
  --engine postgres \
  --engine-version 17.12 \
  --db-instance-class db.t4g.micro \
  --query 'OrderableDBInstanceOptions[].{Version:EngineVersion,Class:DBInstanceClass,Storage:StorageType,MultiAZ:MultiAZCapable}' \
  --output table
```

**Observed result:** PostgreSQL `17.12`, class `db.t4g.micro`, and `gp3` were returned as supported options. The API also showed that the class supports Multi-AZ, but the project design is **Single-AZ**.

### 3.2 Retrieve the Single-AZ On-Demand hourly price

```bash
aws pricing get-products \
  --region us-east-1 \
  --service-code AmazonRDS \
  --filters \
    Type=TERM_MATCH,Field=databaseEngine,Value=PostgreSQL \
    Type=TERM_MATCH,Field=instanceType,Value=db.t4g.micro \
    Type=TERM_MATCH,Field=location,Value="US East (Ohio)" \
    Type=TERM_MATCH,Field=deploymentOption,Value="Single-AZ" \
  --max-results 10 \
  --output json > /tmp/rds-pricing.json
```

Parse the hourly On-Demand price:

```bash
python3 - <<'PY'
import json

data = json.load(open("/tmp/rds-pricing.json"))
for item in data.get("PriceList", []):
    product = json.loads(item)
    attrs = product.get("product", {}).get("attributes", {})
    terms = product.get("terms", {}).get("OnDemand", {})

    for term in terms.values():
        for dimension in term.get("priceDimensions", {}).values():
            if dimension.get("unit") == "Hrs":
                print({
                    "engine": attrs.get("databaseEngine"),
                    "instance": attrs.get("instanceType"),
                    "location": attrs.get("location"),
                    "description": dimension.get("description"),
                    "USD_per_hour": dimension.get("pricePerUnit", {}).get("USD")
                })
PY
```

**Observed running-instance price:** `$0.016/hour` for PostgreSQL `db.t4g.micro`, Single-AZ, Ohio.

Four-hour compute estimate: `4 × $0.016 = $0.064`.

The response also included an unused-capacity reservation line at the same rate. For a normal running RDS instance, use the description explicitly saying **instance hour running PostgreSQL**.

---

## 4. NAT Gateway and Public IPv4 pricing

### 4.1 Initial narrow query (did not return products)

The first attempt used an additional `group=VPC` filter:

```bash
aws pricing get-products \
  --region us-east-1 \
  --service-code AmazonVPC \
  --filters \
    Type=TERM_MATCH,Field=location,Value="US East (Ohio)" \
    Type=TERM_MATCH,Field=group,Value="VPC" \
  --max-results 100 \
  --output json
```

**Observed result:** `0 products returned`.

This does **not** mean NAT Gateway is free or unavailable. The filter was too restrictive for the product records being sought.

### 4.2 Broader AmazonVPC query

```bash
aws pricing get-products \
  --region us-east-1 \
  --service-code AmazonVPC \
  --filters \
    Type=TERM_MATCH,Field=location,Value="US East (Ohio)" \
  --max-results 100 \
  --output json > /tmp/vpc-pricing.json
```

Extract records whose attributes mention NAT or IPv4:

```bash
python3 - <<'PY'
import json

data = json.load(open("/tmp/vpc-pricing.json"))
print("Products returned:", len(data.get("PriceList", [])))

for item in data.get("PriceList", []):
    p = json.loads(item)
    attrs = p.get("product", {}).get("attributes", {})
    family = p.get("product", {}).get("productFamily", "")
    text = str(attrs).lower() + family.lower()

    if "nat" in text or "ipv4" in text:
        print("\\nFamily:", family)
        print("Attributes:", attrs)
        for term in p.get("terms", {}).get("OnDemand", {}).values():
            for dim in term.get("priceDimensions", {}).values():
                print(dim.get("description"), dim.get("pricePerUnit"))
PY
```

**Observed output:** 58 products. The matching public IPv4 entries showed:

| Public IPv4 type | Ohio rate |
|---|---:|
| In-use public IPv4 address | `$0.005/address-hour` |
| Idle public IPv4 address | `$0.005/address-hour` |

The output did not show a NAT Gateway product record in the matching results. A separately checked AWS NAT Gateway pricing reference gave the Ohio rates below; re-check current rates before a future deployment.

| NAT Gateway component | Ohio rate used in planning |
|---|---:|
| NAT Gateway running time | `$0.045/hour` |
| NAT data processing | `$0.045/GB` |

Four-hour NAT Gateway base charge: `4 × $0.045 = $0.18`, excluding data processing and data transfer.

**Architecture note:** The project design uses one NAT Gateway in AZ-A. Private-subnet traffic from AZ-B may cross AZ boundaries to reach it. Include applicable cross-AZ data transfer in the final estimate.

---

## 5. Application Load Balancer (ALB) pricing

### 5.1 Initial query (returned Classic Load Balancer products)

The first query included `productFamily=Load Balancer`:

```bash
aws pricing get-products \
  --region us-east-1 \
  --service-code AWSELB \
  --filters \
    Type=TERM_MATCH,Field=location,Value="US East (Ohio)" \
    Type=TERM_MATCH,Field=productFamily,Value="Load Balancer" \
  --max-results 100 \
  --output json > /tmp/alb-pricing.json
```

The returned records were for a **Classic Load Balancer**, not the project's Application Load Balancer. Do not use the Classic Load Balancer rates for ALB budgeting.

### 5.2 Correct broad query for ELB products

```bash
aws pricing get-products \
  --region us-east-1 \
  --service-code AWSELB \
  --filters \
    Type=TERM_MATCH,Field=location,Value="US East (Ohio)" \
  --max-results 100 \
  --output json > /tmp/elb-all-pricing.json
```

Parse the product descriptions and On-Demand dimensions:

```bash
python3 - <<'PY'
import json

data = json.load(open("/tmp/elb-all-pricing.json"))
print("Products returned:", len(data.get("PriceList", [])))

for item in data.get("PriceList", []):
    p = json.loads(item)
    attrs = p.get("product", {}).get("attributes", {})
    description = attrs.get("groupDescription", "")
    usage = attrs.get("usagetype", "")
    group = attrs.get("group", "")

    print("\\nGroup:", group)
    print("Description:", description)
    print("Usage type:", usage)

    for term in p.get("terms", {}).get("OnDemand", {}).values():
        for dim in term.get("priceDimensions", {}).values():
            print("Price:", dim.get("description"),
                  dim.get("pricePerUnit", {}).get("USD"))
PY
```

**Observed Application Load Balancer rates:**

| Component | Ohio rate |
|---|---:|
| Application Load Balancer hourly charge | `$0.0225/hour` |
| Application Load Balancer LCU | `$0.008/LCU-hour` |

For a four-hour estimate using an illustrative 1 LCU continuously:

- ALB base: `4 × $0.0225 = $0.09`
- LCU: `4 × 1 × $0.008 = $0.032`
- Illustrative total: `$0.122`

The 1-LCU value is a planning assumption, not a guaranteed or fixed usage level. Actual LCU usage depends on traffic and the ALB billing dimensions.

---

## 6. EBS gp3 and RDS storage pricing

### 6.1 Retrieve EBS gp3 products

```bash
aws pricing get-products \
  --region us-east-1 \
  --service-code AmazonEC2 \
  --filters \
    Type=TERM_MATCH,Field=location,Value="US East (Ohio)" \
    Type=TERM_MATCH,Field=volumeType,Value="General Purpose" \
    Type=TERM_MATCH,Field=volumeApiName,Value="gp3" \
  --max-results 100 \
  --output json > /tmp/ebs-pricing.json
```

### 6.2 Retrieve RDS PostgreSQL Single-AZ products

```bash
aws pricing get-products \
  --region us-east-1 \
  --service-code AmazonRDS \
  --filters \
    Type=TERM_MATCH,Field=location,Value="US East (Ohio)" \
    Type=TERM_MATCH,Field=databaseEngine,Value="PostgreSQL" \
    Type=TERM_MATCH,Field=deploymentOption,Value="Single-AZ" \
  --max-results 100 \
  --output json > /tmp/rds-storage-pricing.json
```

### 6.3 Inspect returned products and price dimensions

```bash
python3 - <<'PY'
import json

for filename in [
    "/tmp/ebs-pricing.json",
    "/tmp/rds-storage-pricing.json"
]:
    print("\\n==========", filename, "==========")
    data = json.load(open(filename))
    print("Products:", len(data.get("PriceList", [])))

    for item in data.get("PriceList", []):
        p = json.loads(item)
        attrs = p.get("product", {}).get("attributes", {})
        family = p.get("product", {}).get("productFamily", "")

        print("\\nFamily:", family)
        print("Attributes:", attrs)

        for term in p.get("terms", {}).get("OnDemand", {}).values():
            for dim in term.get("priceDimensions", {}).values():
                print(
                    dim.get("description"),
                    dim.get("unit"),
                    dim.get("pricePerUnit", {}).get("USD")
                )
PY
```

**Observed EBS gp3 result:**

| EBS gp3 configuration | Ohio price |
|---|---:|
| Single-AZ provisioned storage | `$0.08/GB-month` |
| Multi-AZ gp3 configuration returned by API | `$0.16/GB-month` |

For the project, use the **single-AZ** gp3 rate.

Example: two EC2 worker nodes with 30 GiB each means 60 GiB total provisioned EBS storage.

Approximate four-hour storage charge:

`60 GiB × $0.08 × (4 / 730) = $0.0263`

This is a prorated estimate using a 730-hour month. Actual billing follows AWS metering and resource lifetime.

### 6.4 Paginate through all RDS PostgreSQL Single-AZ products

The first RDS query returned 100 products and a `NextToken`. That was an incomplete page, so the gp3 storage rate could not safely be concluded from the first response. The following Python script follows every `NextToken`, then filters for the `Database Storage` product family.

```bash
python3 - <<'PY'
import json
import subprocess

token = None
page = 0
storage_products = []

while True:
    cmd = [
        "aws", "pricing", "get-products",
        "--region", "us-east-1",
        "--service-code", "AmazonRDS",
        "--filters",
        'Type=TERM_MATCH,Field=location,Value=US East (Ohio)',
        'Type=TERM_MATCH,Field=databaseEngine,Value=PostgreSQL',
        'Type=TERM_MATCH,Field=deploymentOption,Value=Single-AZ',
        "--max-results", "100",
        "--output", "json"
    ]

    if token:
        cmd.extend(["--next-token", token])

    result = subprocess.run(cmd, capture_output=True, text=True, check=True)
    data = json.loads(result.stdout)
    page += 1

    for item in data.get("PriceList", []):
        product = json.loads(item)
        if product.get("product", {}).get("productFamily") == "Database Storage":
            storage_products.append(product)

    print(f"Page {page}: {len(data.get('PriceList', []))} products")
    token = data.get("NextToken")
    if not token:
        break

print("\n========== ALL RDS STORAGE PRODUCTS ==========")
print("Total storage products:", len(storage_products))

for product in storage_products:
    attrs = product.get("product", {}).get("attributes", {})
    print("\nUsage Type:", attrs.get("usagetype"))
    print("Volume Type:", attrs.get("volumeType"))
    print("Storage Media:", attrs.get("storageMedia"))
    print("Deployment:", attrs.get("deploymentOption"))

    for term in product.get("terms", {}).get("OnDemand", {}).values():
        for dimension in term.get("priceDimensions", {}).values():
            print("Description:", dimension.get("description"))
            print("Unit:", dimension.get("unit"))
            print("USD:", dimension.get("pricePerUnit", {}).get("USD"))
PY
```

**Observed result on 2026-12-01:** 6 pages were retrieved (100, 100, 100, 100, 100 and 82 products; 582 total product records). Five `Database Storage` products were identified. The PostgreSQL Single-AZ gp3 record was:

| Field | Observed value |
|---|---|
| Usage type | `USE2-RDS:GP3-Storage` |
| Volume type | `General Purpose-GP3` |
| Storage media | SSD |
| Deployment | Single-AZ |
| Product description | `$0.115 per GB-month of provisioned GP3 storage running PostgreSQL` |
| Unit | `GB-Mo` |
| Price | **`$0.115/GB-month`** |

Other storage records returned in the same complete result were gp2 at `$0.115/GB-month`, io1 at `$0.125/GB-month`, io2 at `$0.125/GB-month`, and magnetic at `$0.100/GB-month`. For this project, use the exact gp3 record above; do not substitute EBS pricing.

For the proposed 20 GiB RDS gp3 volume:

- Monthly storage estimate: `20 × $0.115 = $2.30/month`.
- Four-hour prorated estimate: `$2.30 × (4 / 730) = approximately $0.0126`.

This is the RDS storage component only. RDS instance compute, backup storage beyond applicable allowances, data transfer and other applicable charges are separate.

---

## 7. Confirmed pricing snapshot

The following values were observed during this pricing exercise for US East (Ohio). They are a dated snapshot, not a permanent price guarantee.

| Service / component | Configuration | Observed rate |
|---|---|---:|
| EC2 | Linux `t3.medium`, On-Demand | `$0.0416/instance-hour` |
| RDS compute | PostgreSQL `db.t4g.micro`, Single-AZ | `$0.016/instance-hour` |
| EKS control plane | Standard support | `$0.10/cluster-hour` |
| NAT Gateway | Gateway running time | `$0.045/hour` |
| NAT Gateway | Data processing | `$0.045/GB` |
| Public IPv4 | In-use or idle address | `$0.005/address-hour` |
| ALB | Application Load Balancer | `$0.0225/hour` |
| ALB | LCU | `$0.008/LCU-hour` |
| EBS | gp3, Single-AZ | `$0.08/GB-month` |
| RDS storage | PostgreSQL gp3, Single-AZ | `$0.115/GB-month` |

### Known four-hour subtotal (illustrative)

Assumptions:
- One EKS cluster on standard support.
- Two `t3.medium` worker nodes.
- One `db.t4g.micro` RDS instance.
- One NAT Gateway.
- One ALB.
- One LCU continuously for the ALB.
- One public IPv4 address for four hours.

| Component | Four-hour estimate |
|---|---:|
| EKS control plane | `$0.4000` |
| Two EC2 nodes | `$0.3328` |
| RDS compute | `$0.0640` |
| NAT Gateway running time | `$0.1800` |
| ALB base | `$0.0900` |
| ALB (assumed 1 LCU) | `$0.0320` |
| One public IPv4 | `$0.0200` |
| EBS gp3 (60 GiB, four-hour prorated) | `$0.0263` |
| RDS gp3 (20 GiB, four-hour prorated) | `$0.0126` |
| **Illustrative subtotal** | **`$1.1577`** |

This is **not** the final project cost or a guaranteed maximum. It excludes, among other things:
- Actual public IPv4 count (NAT Gateway and load balancer networking may require additional public addresses).
- The EBS and RDS storage amounts included above are prorated estimates; snapshots and backup usage are excluded.
- NAT data processing and cross-AZ data transfer.
- ALB LCU usage beyond the illustrative assumption.
- CloudWatch log ingestion, storage and alarms.
- ECR image storage and transfer.
- Secrets Manager usage.
- Any additional resources or longer-than-planned runtime.
- Taxes and any account-specific credits/discounts.

---

## 8. Cost-control and deployment checklist

Before any deployment:

1. Re-run price queries for the selected region and exact instance/storage configuration.
2. Confirm the current EKS version and supported node AMI.
3. Confirm the actual number of public IPv4 addresses used by the final design.
4. RDS PostgreSQL Single-AZ gp3 storage was confirmed at `$0.115/GB-month` in the 2026-12-01 Pricing API pagination output; re-query before future deployments because prices can change.
5. Estimate NAT data processing and cross-AZ traffic.
6. Estimate ALB LCU usage based on the planned test traffic.
7. Include CloudWatch, ECR, Secrets Manager, backup and snapshot charges.
8. Keep the deployment window short and record the time resources become billable.
9. Run the documented cleanup after testing.
10. Verify that all billable resources are deleted; check for retained snapshots, EBS volumes, public IPs, NAT Gateways, load balancers, log groups and ECR images.

The account's USD 5 budget alert is a monitoring threshold, **not a hard spending cap**. AWS Budgets alerts do not automatically stop or delete resources. The project must still use explicit cost checks and cleanup verification.

---

## 9. Useful commands for later verification

Check active AWS identity:

```bash
aws sts get-caller-identity
```

Check the configured default region:

```bash
aws configure get region
```

Check EKS Kubernetes versions currently offered in Ohio:

```bash
aws eks describe-cluster-versions \
  --region us-east-2 \
  --query 'clusterVersions[].{Version:clusterVersion,Status:status}' \
  --output table
```

Check RDS orderable PostgreSQL options for the selected class:

```bash
aws rds describe-orderable-db-instance-options \
  --region us-east-2 \
  --engine postgres \
  --engine-version 17.12 \
  --db-instance-class db.t4g.micro \
  --query 'OrderableDBInstanceOptions[].{Version:EngineVersion,Class:DBInstanceClass,Storage:StorageType,MultiAZ:MultiAZCapable}' \
  --output table
```

---

## 10. Project safety rule

**Pricing discovery does not provision AWS resources.**

No `terraform apply`, CloudFormation deployment, EKS creation, RDS creation, NAT Gateway creation or load balancer creation is authorized by this document. Provisioning remains blocked until architecture, Terraform/CloudFormation code, validation, final cost estimate, deployment runbook and cleanup runbook have all been reviewed and the project owner explicitly approves deployment.
